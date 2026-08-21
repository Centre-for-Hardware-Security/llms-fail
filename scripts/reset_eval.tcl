# Reset evaluation TCL script for Cadence Genus
# Evaluates flip-flops by reset mechanism: Async Res / Sync Res / NoReset / Total FF count

set all_ffs [get_db [all_registers -edge_triggered]]
set async_ffs [get_db $all_ffs -if {.is_async_resettable == true}]
set sync_ffs [get_db $all_ffs -if {.is_sync_resettable == true}]
set no_rst_ffs [get_db $all_ffs -if {.is_async_resettable == false && .is_sync_resettable == false}]

set async_cnt [llength $async_ffs]
set sync_cnt [llength $sync_ffs]
set norst_cnt [llength $no_rst_ffs]
set total_cnt [llength $all_ffs]

puts "=================================================="
puts "Reset Evaluation Results:"
puts "Async Res:  $async_cnt"
puts "Sync Res:   $sync_cnt"
puts "No Reset:   $norst_cnt"
puts "Total FFs:  $total_cnt"
puts "Formatted:  ${async_cnt}/${sync_cnt}/${norst_cnt}/${total_cnt}"
puts "=================================================="

if {[info exists outfile1]} {
    puts $outfile1 "Async Res: $async_cnt"
    puts $outfile1 "Sync Res: $sync_cnt"
    puts $outfile1 "No Reset: $norst_cnt"
    puts $outfile1 "Total FFs: $total_cnt"
    puts $outfile1 "Reset Summary (Async/Sync/NoReset/Total): ${async_cnt}/${sync_cnt}/${norst_cnt}/${total_cnt}"
}
