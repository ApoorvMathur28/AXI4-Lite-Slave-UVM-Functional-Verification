// axi_agent.sv
`include "uvm_macros.svh"
import uvm_pkg::*;

class axi_agent extends uvm_agent;
    `uvm_component_utils(axi_agent)

    axi_sequencer seqr;
    axi_driver    drv;
    axi_monitor   mon;

    function new(string name = "axi_agent", uvm_component parent = null);
        super.new(name, parent);
    endfunction

    function void build_phase(uvm_phase phase);
        super.build_phase(phase);
        mon = axi_monitor::type_id::create("mon", this);
        if (get_is_active() == UVM_ACTIVE) begin
            seqr = axi_sequencer::type_id::create("seqr", this);
            drv  = axi_driver::type_id::create("drv", this);
        end
    endfunction

    function void connect_phase(uvm_phase phase);
        super.connect_phase(phase);
        if (get_is_active() == UVM_ACTIVE) begin
            drv.seq_item_port.connect(seqr.seq_item_export);
        end
    endfunction

endclass