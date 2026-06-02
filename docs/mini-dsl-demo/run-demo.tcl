#!/usr/bin/env tclsh
# Demo: Mini-Filter-DSL parsen und auf Tabellendaten anwenden.
#
#   tclsh run-demo.tcl
#   tclsh run-demo.tcl 'name = "bob" AND qty > 2'
#
# Voraussetzung: mini/parser-1.0.tm (tclsh tools/regen-parser.tcl)

package require Tcl 8.6

set root [file dirname [file normalize [info script]]]
lappend auto_path [file join $root mini]

if {![file exists [file join $root mini parser-1.0.tm]]} {
    puts stderr "parser-1.0.tm fehlt — bitte ausführen:"
    puts stderr "  tclsh tools/regen-parser.tcl"
    exit 1
}

package require minifilter::parser
package require minifilter::eval

set samples {
    {name bob qty 5 status open}
    {name ann qty 2 status open}
    {name bob qty 1 status closed}
}

set query {name = "bob" AND qty > 2}
if {[llength $argv]} {
    set query [join $argv " "]
}

puts "Query: $query"
puts ""

set parser [minifilter::Parser new]
if {[catch {$parser parset $query} ast err]} {
    puts "Syntaxfehler: $err"
    $parser destroy
    exit 1
}
$parser destroy

package require pt::ast
puts "AST:"
puts [pt::ast print $ast]
puts ""

set ::minifilter::eval::input $query
set expr [minifilter::eval::astToExpr $ast]
puts "Generierter Tcl-Ausdruck (Demo):"
puts "  $expr"
puts ""
puts "Treffer:"

foreach row $samples {
    if {[minifilter::eval::matchRow $ast row]} {
        puts "  $row"
    }
}

puts ""
puts "Fertig."
