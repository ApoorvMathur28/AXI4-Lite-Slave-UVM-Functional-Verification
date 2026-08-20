// axi_env.sv
`include "uvm_macros.svh"
import uvm_pkg::*;

class axi_env extends uvm_env;
    `uvm_component_utils(axi_env)

    axi_agent      agt;
    axi_scoreboard sb;

    function new(string name = "axi_env", uvm_component parent = null);
        super.new(name, parent);
    endfunction

    function void build_phase(uvm_phase phase);
        super.build_phase(phase);
        agt = axi_agent::type_id::create("agt", this);
        sb  = axi_scoreboard::type_id::create("sb", this);
    endfunction

    function void connect_phase(uvm_phase phase);
        super.connect_phase(phase);
        agt.mon.ap.connect(sb.sb_imp);
    endfunction

endclass