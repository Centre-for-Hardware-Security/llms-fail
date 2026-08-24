set outfile1 [open "../reports/$DESIGN.misc.rep" w+]

set myflops [get_cells -hierarchical -filter "is_sequential==true"]
puts $outfile1 "number of seqHcells = [sizeof_collection $myflops]"

set sum 0.0
set high 0.0
set high_name ""
set low 1.0
set low_name ""
set flop_count 0

foreach_in_collection flop $myflops {
	set q_pin [get_db $flop .pins -if {.direction == out && (.name == */qn)}]
    
	if {$q_pin == ""} {
		set q_pin [get_db $flop .pins -if {.direction == out && (.name == */q)}]
		if {$q_pin == ""} { 
	    		continue; # this is important to get rid of CG cells that appear in $myflops
		}
	}

	set flop_count [expr $flop_count + 1]
	#set pin_rate [get_db $d_pin .lp_computed_toggle_rate]
	#echo "Cell: [get_db $flop .name] -> D-Pin: [get_db $d_pin .name] -> Toggle Rate: $pin_rate"

	set pin_rate [get_db $q_pin .lp_computed_toggle_rate]
	echo "Cell: [get_db $flop .name] -> Q-Pin: [get_db $q_pin .name] -> Toggle Rate: $pin_rate"
	set sum [expr $sum + $pin_rate]
	if {$pin_rate > $high} {
		set high $pin_rate
		set high_name $q_pin
	};
	if {$pin_rate < $low} {
		set low $pin_rate
		set low_name $q_pin
	};
}
# here we multiply by 100 to get percentage values. we also multiply by 10 because of genus units, it measures toggles per time not toggles per clock cycle.
echo "total sum is $sum"
echo "lowest toggle rate is [expr $low*100*10] from $low_name"
puts $outfile1 "lowest toggle rate is [expr $low*100*10] from $low_name"
echo "average toggle is [expr 100*10*$sum/$flop_count]"
puts $outfile1 "average toggle is [expr 100*10*$sum/$flop_count]"
echo "highest toggle rate is [expr 100*10*$high] from $high_name"
puts $outfile1 "highest toggle rate is [expr 100*10*$high] from $high_name"

set mymessages [get_db messages .base_name]
set mycounts [get_db messages .count]

set list_a $mymessages
set list_b $mycounts

foreach item_a $list_a item_b $list_b {
	if {$item_a == "GLO-12"} {
		puts "FF const 0: $item_a $item_b"
		puts $outfile1 "FF const 0: $item_a $item_b"
	}
	if {$item_a == "GLO-13"} {
		puts "FF const 1: $item_a $item_b"
		puts $outfile1 "FF const 1: $item_a $item_b"
	}
	if {$item_a == "GLO-32"} {
		puts "FF no load: $item_a $item_b"
		puts $outfile1 "FF no load: $item_a $item_b"
	}
	if {$item_a == "GLO-40"} {
		puts "Comb duplicate: $item_a $item_b"
		puts $outfile1 "Comb duplicate: $item_a $item_b"
	}
	if {$item_a == "GLO-45"} {
		puts "FF feedself: $item_a $item_b"
		puts $outfile1 "FF feedself: $item_a $item_b"
	}
	if {$item_a == "CDFG-508"} {
		puts "Unused register: $item_a $item_b"
		puts $outfile1 "Unused register
		: $item_a $item_b"
	}
}

close $outfile1
  

#other interesting commands below
#joules does not take lp_default_toggle, instead you have to use
#set_vectorless_controls -pi_rate 0.99 -clock_unrelated 1MHz
#which sets all PIs related to a clock to a given toggle rate and for all those unrelated it sets a frequency.
#to use this command, genus has to be started with genus -lic Joules_XL
#and the compute_power command has to be called prior to report power prior to eval.tcl
