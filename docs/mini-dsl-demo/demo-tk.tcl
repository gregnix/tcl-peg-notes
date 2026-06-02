#!/usr/bin/env wish
# Tk-Demo: Filter-DSL eingeben, bei Return parsen und Ergebnisliste aktualisieren.

package require Tcl 8.6
package require Tk

set root [file dirname [file normalize [info script]]]
lappend auto_path [file join $root mini]

if {![file exists [file join $root mini parser-1.0.tm]]} {
    tk_messageBox -icon error -message \
        "parser-1.0.tm fehlt.\n\nBitte: tclsh tools/regen-parser.tcl"
    exit 1
}

package require minifilter::parser
package require minifilter::eval

set ::rows {
    {name bob qty 5 status open}
    {name ann qty 2 status open}
    {name bob qty 1 status closed}
}

proc refresh {} {
    set q [.ent get]
    .out delete 1.0 end
    .status configure -text ""

    if {$q eq ""} {
        foreach row $::rows {
            .out insert end "$row\n"
        }
        return
    }

    set parser [minifilter::Parser new]
    if {[catch {$parser parset $q} ast err]} {
        $parser destroy
        .status configure -text "Syntax: $err" -foreground red
        return
    }
    $parser destroy

    set ::minifilter::eval::input $q
    .status configure -text "OK" -foreground darkgreen

    foreach row $::rows {
        if {[minifilter::eval::matchRow $ast row]} {
            .out insert end "$row\n"
        }
    }
}

wm title . "Mini-Filter-DSL"
ttk::label .lbl -text "Filter (z.B. name = \"bob\" AND qty > 2):"
ttk::entry .ent -width 50
.ent insert 0 {name = "bob" AND qty > 2}
ttk::label .status -text ""
ttk::label .olbl -text "Treffer:"
text .out -height 8 -width 60 -font {TkFixedFont 10}

pack .lbl -anchor w -padx 8 -pady {8 2}
pack .ent -fill x -padx 8
pack .status -anchor w -padx 8 -pady 2
pack .olbl -anchor w -padx 8 -pady {8 2}
pack .out -fill both -expand 1 -padx 8 -pady {0 8}

bind .ent <Return> refresh
after idle refresh
