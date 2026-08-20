// axi_monitor.sv
`include "uvm_macros.svh"
import uvm_pkg::*;

class axi_monitor extends uvm_component;
    `uvm_component_utils(axi_monitor)

    virtual axi_if vif;
    uvm_analysis_port #(axi_transaction) ap;

    axi_transaction last_tr;

    covergroup cg;
        option.per_instance = 1;

        cp_addr: coverpoint last_tr.addr {
            bins reg0 = {8'h00};
            bins reg1 = {8'h04};
            bins reg2 = {8'h08};
            bins reg3 = {8'h0C};
            bins bad  = {8'hF0};
        }

        cp_rw: coverpoint last_tr.is_write {
            bins write = {1};
            bins read  = {0};
        }

        cp_resp: coverpoint last_tr.resp {
            bins okay   = {2'b00};
            bins slverr = {2'b10};
        }

        cross_addr_rw: cross cp_addr, cp_rw;
    endgroup

    function new(string name = "axi_monitor", uvm_component parent = null);
        super.new(name, parent);
        cg = new();
    endfunction

    function void build_phase(uvm_phase phase);
        super.build_phase(phase);
        if (!uvm_config_db#(virtual axi_if)::get(this, "", "vif", vif))
            `uvm_fatal("NOVIF", "virtual interface not set for monitor")
        ap = new("ap", this);
    endfunction

    task run_phase(uvm_phase phase);
        forever begin
            fork
                watch_write();
                watch_read();
            join_any
            disable fork;
        end
    endtask

    task watch_write();
        axi_transaction tr;
        bit [7:0] addr;
        forever begin
            @(posedge vif.ACLK);
            if (vif.AWVALID && vif.AWREADY) begin
                addr = vif.AWADDR;
                while (!(vif.BVALID && vif.BREADY)) @(posedge vif.ACLK);
                tr = axi_transaction::type_id::create("tr");
                tr.is_write = 1;
                tr.addr     = addr;
                tr.data     = vif.WDATA;
                tr.resp     = vif.BRESP;
                last_tr     = tr;
                cg.sample();
                ap.write(tr);
                return;
            end
        end
    endtask

    task watch_read();
        axi_transaction tr;
        bit [7:0] addr;
        forever begin
            @(posedge vif.ACLK);
            if (vif.ARVALID && vif.ARREADY) begin
                addr = vif.ARADDR;
                while (!(vif.RVALID && vif.RREADY)) @(posedge vif.ACLK);
                tr = axi_transaction::type_id::create("tr");
                tr.is_write = 0;
                tr.addr     = addr;
                tr.data     = vif.RDATA;
                tr.resp     = vif.RRESP;
                last_tr     = tr;
                cg.sample();
                ap.write(tr);
                return;
            end
        end
    endtask

    function void report_phase(uvm_phase phase);
        super.report_phase(phase);
        `uvm_info("COV", $sformatf("Functional coverage: %0.2f%%", cg.get_coverage()), UVM_LOW)
    endfunction

endclass