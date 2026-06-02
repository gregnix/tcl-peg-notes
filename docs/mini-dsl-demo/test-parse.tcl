lappend auto_path [file normalize [file dirname [info script]]/mini]
package require minifilter::parser
set p [minifilter::Parser new]
set q {qty > 2}
puts "parse: $q"
if {[catch {$p parset $q} ast err]} {
    puts "ERR: $err"
} else {
    puts "OK root=[lindex $ast 0]"
}
$p destroy
