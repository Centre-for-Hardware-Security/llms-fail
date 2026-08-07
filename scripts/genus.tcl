set RTL_PATH "../rtl/"
set LIB_PATH "../../tutorial_genus/lib/"
set LEF_PATH "../../tutorial_genus/lef/scaled/"
set TLEF_PATH "../../tutorial_genus/techlef/"

set LIB_LIST { asap7sc7p5t_AO_LVT_TT_nldm_211120.lib   asap7sc7p5t_INVBUF_LVT_TT_nldm_220122.lib   asap7sc7p5t_OA_LVT_TT_nldm_211120.lib   asap7sc7p5t_SEQ_LVT_TT_nldm_220123.lib   asap7sc7p5t_SIMPLE_LVT_TT_nldm_211120.lib }
set LEF_LIST { asap7_tech_4x_201209.lef asap7sc7p5t_28_L_4x_220121a.lef}

set_db init_lib_search_path "$LIB_PATH $LEF_PATH $TLEF_PATH"
set_db init_hdl_search_path $RTL_PATH 
set_db / .library "$LIB_LIST"
set_db lef_library "$LEF_LIST"

set_db lp_insert_clock_gating true

# pick ONE design at a time
#set DESIGN "BITWIDTH-CEX1"
#set DESIGN "BITWIDTH-CEX2"
#set DESIGN "BITWIDTH-CEX3"
#set DESIGN "BITWIDTH-CEX4"
#set DESIGN "BITWIDTH-CEX5"
#set DESIGN "BITWIDTH-CEX6"
#set DESIGN "BITWIDTH-CEX7"
#set DESIGN "BITWIDTH-CEX8"
#set DESIGN "BITWIDTH-CEX9"
#set DESIGN "BITWIDTH-CEX10"
#set DESIGN "DEAD-CEX1"
#set DESIGN "DEAD-CEX2"
set DESIGN "AES1"
#set DESIGN "AES2"
#set DESIGN "KEC1"
#set DESIGN "KEC2"
#set DESIGN "RSA1"
#set DESIGN "RSA2"
#set DESIGN "SHA1"
#set DESIGN "SHA2"

#set RTL_LIST {ex1-tmr.v}
#set RTL_LIST {ex2-tmr.v}
#set RTL_LIST {ex3-tmr.v}
#set RTL_LIST {ex4-tmr.v}
#set RTL_LIST {ex5-tmr.v}

if {$DESIGN == "BITWIDTH-CEX1"} {
	set RTL_LIST {cexs/bitwidth-cex1.v}
	read_hdl ${RTL_LIST}	
}

if {$DESIGN == "BITWIDTH-CEX2"} {
	set RTL_LIST {cexs/bitwidth-cex2.v}
	read_hdl ${RTL_LIST}	
}

if {$DESIGN == "BITWIDTH-CEX3"} {
	set RTL_LIST {cexs/bitwidth-cex3.v}
	read_hdl ${RTL_LIST}	
}

if {$DESIGN == "BITWIDTH-CEX4"} {
	set RTL_LIST {cexs/bitwidth-cex4.v}
	read_hdl ${RTL_LIST}	
}

if {$DESIGN == "BITWIDTH-CEX5"} {
	set RTL_LIST {cexs/bitwidth-cex5.v}
	read_hdl ${RTL_LIST}	
}

if {$DESIGN == "BITWIDTH-CEX6"} {
	set RTL_LIST {cexs/bitwidth-cex6.v}
	read_hdl ${RTL_LIST}	
}

if {$DESIGN == "BITWIDTH-CEX7"} {
	set RTL_LIST {cexs/bitwidth-cex7.v}
	read_hdl ${RTL_LIST}	
}

if {$DESIGN == "BITWIDTH-CEX8"} {
	set RTL_LIST {cexs/bitwidth-cex8.v}
	read_hdl ${RTL_LIST}	
}

if {$DESIGN == "BITWIDTH-CEX9"} {
	set RTL_LIST {cexs/bitwidth-cex9.v}
	read_hdl ${RTL_LIST}	
}

if {$DESIGN == "BITWIDTH-CEX10"} {
	set RTL_LIST {cexs/bitwidth-cex10.v}
	read_hdl ${RTL_LIST}
}

if {$DESIGN == "DEAD-CEX1"} {
	set RTL_LIST {cexs/deadcode-cex1.v}
	read_hdl ${RTL_LIST}
}

if {$DESIGN == "DEAD-CEX2"} {
	set RTL_LIST {cexs/deadcode-cex2.v}
	read_hdl ${RTL_LIST}
}

if {$DESIGN == "AES1"} {
	set RTL_LIST {crypto/aes1.v}
	read_hdl ${RTL_LIST}	
}

if {$DESIGN == "AES2"} {
	set RTL_LIST {crypto/aes2.v}
	read_hdl ${RTL_LIST}
}

if {$DESIGN == "KEC1"} {
	set RTL_LIST {crypto/keccak1.sv}
	read_hdl ${RTL_LIST} -sv
}

if {$DESIGN == "KEC2"} {
	set RTL_LIST {crypto/keccak2.sv}
	read_hdl ${RTL_LIST} -sv
}

if {$DESIGN == "RSA1"} {
	# needed to compile one unusual vhdl construct in rsa
	set_db hdl_enable_real_support true
	set RTL_LIST {crypto/rsa1.sv}
	set RTL_LIST_VHDL {crypto/rsa1.vhd}
	read_hdl ${RTL_LIST} -sv	
	read_hdl ${RTL_LIST_VHDL} -language vhdl
}

if {$DESIGN == "RSA2"} {
	set RTL_LIST {crypto/rsa2.v}
	read_hdl ${RTL_LIST}	
}

if {$DESIGN == "SHA1"} {
	set RTL_LIST {crypto/sha256.v}
	read_hdl ${RTL_LIST}
}

if {$DESIGN == "SHA2"} {
	set RTL_LIST {crypto/sha256.vhd}
	read_hdl ${RTL_LIST} -language vhdl
}

elaborate
create_clock -name "clk" -period 10000 [get_ports clk]

syn_generic
syn_map
syn_opt


write_hdl > ../netlists/$DESIGN.v
report area > ../reports/$DESIGN.area.rep
report gates > ../reports/$DESIGN.gates.rep
report power > ../reports/$DESIGN.power.rep
report clock_gating > ../reports/$DESIGN.clock_gating.rep
source ../scripts/eval.tcl

