# Reset evaluation TCL script for Cadence Genus
# Evaluates flip-flops by reset mechanism: Async Res / Sync Res / NoReset / Total FF count

proc report_flop_types {} {
    # Diagnostic: show which lib cells fall into each bucket
    set lc_async [get_lib_cells -quiet -filter {is_sequential == true && async_clear_pins != ""}]
    set lc_sync  [get_lib_cells -quiet -filter {is_sequential == true && sync_clear_pins != "" && async_clear_pins == ""}]
    set lc_plain [get_lib_cells -quiet -filter {is_sequential == true && sync_clear_pins == "" && async_clear_pins == ""}]

    puts "\n-- Lib cells per category --"
    puts "  async: [get_db $lc_async .full_name]"
    puts "  sync : [get_db $lc_sync  .full_name]"
    puts "  plain: [get_db $lc_plain .full_name]"

    set cnt_async 0
    set cnt_sync  0
    set cnt_plain 0

    # For each mapped sequential instance, query the lib_cell object directly
    # and check its async_clear_pins / sync_clear_pins attributes.
    foreach_in_collection cell [get_cells -hierarchical -filter {is_sequential == true}] {
        set lc         [get_db $cell .lib_cell]
        set async_pins [get_db $lc .async_clear_pins]
        set sync_pins  [get_db $lc .sync_clear_pins]

        if {$async_pins ne ""} {
            incr cnt_async
        } elseif {$sync_pins ne ""} {
            incr cnt_sync
        } else {
	    if {$lc != "lib_cell:default_emulate_libset_max/asap7sc7p5t_SEQ_LVT_TT_nldm_220123/ICGx1_ASAP7_75t_L"} {
                incr cnt_plain
		echo $lc
	    }	    
        }
    }

    set total [expr {$cnt_async + $cnt_sync + $cnt_plain}]
    puts "\n============================================"
    puts " Flop-type report"
    puts "--------------------------------------------"
    puts [format "  Async reset FFs : %d" $cnt_async]
    puts [format "  Sync reset FFs  : %d" $cnt_sync]
    puts [format "  Plain FFs       : %d" $cnt_plain]
    puts "--------------------------------------------"
    puts [format "  Total seq cells : %d" $total]
    puts "============================================\n"
}

