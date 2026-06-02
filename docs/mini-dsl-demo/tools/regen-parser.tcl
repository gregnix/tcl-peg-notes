#!/usr/bin/env tclsh
# Parser aus grammar/mini.peg erzeugen (tcllib: package require pt::pgen)

package require Tcl 8.6
if {[catch {package require pt::pgen} err]} {
    puts stderr "pt::pgen fehlt: $err"
    puts stderr "tcllib installieren oder einen lokalen tcllib-modules-Pfad in auto_path legen."
    exit 1
}

set here [file dirname [file normalize [info script]]]
set root [file dirname $here]
set grammarFile [file join $root grammar mini.peg]
set outFile [file join $root mini parser-1.0.tm]

set fh [open $grammarFile r]
set grammar [read $fh]
close $fh

set code [pt::pgen peg $grammar oo \
    -class ::minifilter::Parser \
    -package minifilter::parser \
    -version 1.0]

set fh [open $outFile w]
puts $fh $code
close $fh
puts "wrote $outFile"
