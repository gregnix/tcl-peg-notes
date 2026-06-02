# Mini-DSL: AST -> Tcl-Ausdruck (nur Demo, kein eval auf Roh-Input)
package provide minifilter::eval 1.0

namespace eval minifilter::eval {}

proc minifilter::eval::astToExpr {ast} {
    lassign $ast tag start end
    switch -exact -- $tag {
        Query   { return [astToExpr [lindex $ast 3]] }
        OrExpr  { return [joinOr $ast] }
        AndExpr { return [joinAnd $ast] }
        Compare { return [compareExpr $ast] }
        default {
            return -code error "unbekannter AST-Knoten: $tag"
        }
    }
}

proc minifilter::eval::joinOr {ast} {
    set parts [list]
    foreach child [lrange $ast 3 end] {
        if {[lindex $child 0] eq "OrOp"} continue
        lappend parts [astToExpr $child]
    }
    if {[llength $parts] == 1} { return [lindex $parts 0] }
    return [join $parts " || "]
}

proc minifilter::eval::joinAnd {ast} {
    set parts [list]
    foreach child [lrange $ast 3 end] {
        if {[lindex $child 0] eq "AndOp"} continue
        lappend parts [astToExpr $child]
    }
    if {[llength $parts] == 1} { return [lindex $parts 0] }
    return [join $parts " && "]
}

proc minifilter::eval::compareExpr {ast} {
    set ident ""
    set op ""
    set val ""
    foreach child [lrange $ast 3 end] {
        switch -exact -- [lindex $child 0] {
            Ident {
                set ident [leafText $child]
            }
            CompOp {
                set op [leafText $child]
            }
            Value {
                set val [valueText $child]
            }
        }
    }
    set ref "\[dict get \$data [list $ident]\]"
    switch -exact -- $op {
        "="  { return [format {%s eq {%s}} $ref $val] }
        "!=" { return [format {%s ne {%s}} $ref $val] }
        "<"  { return [format {%s < %s} $ref $val] }
        ">"  { return [format {%s > %s} $ref $val] }
        "<=" { return [format {%s <= %s} $ref $val] }
        ">=" { return [format {%s >= %s} $ref $val] }
        default { return -code error "unbekannter Operator: $op" }
    }
}

proc minifilter::eval::leafText {ast} {
    lassign $ast _ start end
    return [string range $::minifilter::eval::input $start $end]
}

proc minifilter::eval::valueText {ast} {
    set child [lindex $ast 3]
    set raw [leafText $child]
    if {[string index $raw 0] eq "\""} {
        return [string range $raw 1 end-1]
    }
    return $raw
}

proc minifilter::eval::matchRow {ast dataVar} {
    upvar 1 $dataVar data
    set expr [astToExpr $ast]
    return [expr $expr]
}

proc minifilter::eval::parseAndFilter {parser text rowsVar} {
    upvar 1 $rowsVar rows
    variable input
    set input $text
  set ast [$parser parse -string $text]
    set out [list]
    foreach row $rows {
        if {[matchRow $ast row]} {
            lappend out $row
        }
    }
    return $out
}
