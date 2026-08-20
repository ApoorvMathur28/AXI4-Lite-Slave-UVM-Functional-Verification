// axi_scoreboard.sv
`include "uvm_macros.svh"
import uvm_pkg::*;

class axi_scoreboard extends uvm_component;
    `uvm_component_utils(axi_scoreboard)

    uvm_analysis_imp #(axi_transaction, axi_scoreboard) sb_imp;
    logic [31:0] mirror [0:3];

    function new(string name = "axi_scoreboard", uvm_component parent = null);
        super.new(name, parent);
    endfunction

    function void build_phase(uvm_phase phase);
        super.build_phase(phase);
        sb_imp = new("sb_imp", this);
        foreach (mirror[i]) mirror[i] = '0;
    endfunction

    function void write(axi_transaction tr);
        bit addr_valid;
        addr_valid = (tr.addr inside {8'h00, 8'h04, 8'h08, 8'h0C});

        if (tr.is_write) begin
            if (addr_valid) begin
                mirror[tr.addr[3:2]] = tr.data;
                if (tr.resp !== 2'b00)
                    `uvm_error("SB", $sformatf("WRITE addr=0x%0h got resp=%0d, expected OKAY", tr.addr, tr.resp))
                else
                    `uvm_info("SB", $sformatf("WRITE OK addr=0x%0h data=0x%0h", tr.addr, tr.data), UVM_LOW)
            end else begin
                if (tr.resp !== 2'b10)
                    `uvm_error("SB", $sformatf("WRITE addr=0x%0h got resp=%0d, expected SLVERR", tr.addr, tr.resp))
                else
                    `uvm_info("SB", $sformatf("WRITE correctly rejected addr=0x%0h (SLVERR)", tr.addr), UVM_LOW)
            end
        end else begin
            if (addr_valid) begin
                if (tr.data !== mirror[tr.addr[3:2]])
                    `uvm_error("SB", $sformatf("READ addr=0x%0h data=0x%0h expected=0x%0h", tr.addr, tr.data, mirror[tr.addr[3:2]]))
                else
                    `uvm_info("SB", $sformatf("READ OK addr=0x%0h data=0x%0h", tr.addr, tr.data), UVM_LOW)
            end else begin
                if (tr.resp !== 2'b10)
                    `uvm_error("SB", $sformatf("READ addr=0x%0h got resp=%0d, expected SLVERR", tr.addr, tr.resp))
                else
                    `uvm_info("SB", $sformatf("READ correctly rejected addr=0x%0h (SLVERR)", tr.addr), UVM_LOW)
            end
        end
    endfunction

endclass