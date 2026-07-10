set RTL_PATH		"../rtl/"
set LIB_PATH 		"../../tutorial_genus/lib/"
set LEF_PATH		"../../tutorial_genus/lef/scaled/"
set TLEF_PATH		"../../tutorial_genus/techlef/"

set LIB_LIST { asap7sc7p5t_AO_LVT_TT_nldm_211120.lib   asap7sc7p5t_INVBUF_LVT_TT_nldm_220122.lib   asap7sc7p5t_OA_LVT_TT_nldm_211120.lib   asap7sc7p5t_SEQ_LVT_TT_nldm_220123.lib   asap7sc7p5t_SIMPLE_LVT_TT_nldm_211120.lib }
set LEF_LIST { asap7_tech_4x_201209.lef asap7sc7p5t_28_L_4x_220121a.lef}

set_db init_lib_search_path "$LIB_PATH $LEF_PATH $TLEF_PATH"
set_db init_hdl_search_path $RTL_PATH 
set_db / .library "$LIB_LIST"
set_db lef_library "$LEF_LIST"

set_db lp_insert_clock_gating true
# needed to compile one unusual vhdl construct in rsa.vhd
set_db hdl_enable_real_support true 

set RTL_LIST {ex1-bitwidth.v}
set RTL_LIST {ex2-bitwidth.v}
set RTL_LIST {ex3-bitwidth.v}
set RTL_LIST {ex4-bitwidth.v}
set RTL_LIST {ex5-bitwidth.v}
#example 6 could be flipped module order
set RTL_LIST {ex1-tmr.v}
#set RTL_LIST {ex2-tmr.v}
set RTL_LIST {ex3-tmr.v}
set RTL_LIST {ex4-tmr.v}
set RTL_LIST {ex5-tmr.v}

# crypto samples
set RTL_LIST {crypto/sha256.v}
set RTL_LIST {crypto/aes.v}
set RTL_LIST {crypto/aes2.v}
set RTL_LIST {crypto/keccak.sv}
set RTL_LIST {crypto/rsa.sv}
set RTL_LIST_VHDL {crypto/rsa.vhd}

read_hdl ${RTL_LIST} -sv
read_hdl ${RTL_LIST_VHDL} -language vhdl
elaborate
create_clock -name "clk" -period 10000 [get_ports clk]

syn_generic
syn_map
syn_opt

report gates
report clock_gating
report power

#write_hdl > $DESIGN.netlist.v
#report clocks > ./$DESIGN.clocks.rep
#report timing > ./$DESIGN.timing.rep
#report area   > ./$DESIGN.area.rep
#report gates  > ./$DESIGN.gates.rep
#report power  > ./$DESIGN.power.rep


