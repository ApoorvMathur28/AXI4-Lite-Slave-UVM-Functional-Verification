// axi_test.sv
`include "uvm_macros.svh"
import uvm_pkg::*;

class axi_base_test extends uvm_test;
    `uvm_component_utils(axi_base_test)

    axi_env env;
    virtual axi_if vif;

    function new(string name = "axi_base_test", uvm_component parent = null);
        super.new(name, parent);
    endfunction

    function void build_phase(uvm_phase phase);
        super.build_phase(phase);
        if (!uvm_config_db#(virtual axi_if)::get(this, "", "vif", vif))
            `uvm_fatal("NOVIF", "virtual interface not set for test")
        env = axi_env::type_id::create("env", this);
    endfunction

   task run_phase(uvm_phase phase);
    axi_directed_sequence dseq;
    axi_basic_sequence    rseq;
    phase.raise_objection(this);

    @(posedge vif.ARESETN);
    repeat (2) @(posedge vif.ACLK);

    dseq = axi_directed_sequence::type_id::create("dseq");
    dseq.start(env.agt.seqr);

    rseq = axi_basic_sequence::type_id::create("rseq");
    rseq.start(env.agt.seqr);

    repeat (5) @(posedge vif.ACLK);
    phase.drop_objection(this);
endtask

endclass