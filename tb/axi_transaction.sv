// axi_transaction.sv
`include "uvm_macros.svh"
import uvm_pkg::*;

class axi_transaction extends uvm_sequence_item;

    rand bit [7:0]  addr;
    rand bit [31:0] data;
    rand bit        is_write;
    bit [1:0]       resp;

    constraint addr_c {
        addr inside {8'h00, 8'h04, 8'h08, 8'h0C, 8'hF0};
    }

    `uvm_object_utils_begin(axi_transaction)
        `uvm_field_int(addr, UVM_ALL_ON)
        `uvm_field_int(data, UVM_ALL_ON)
        `uvm_field_int(is_write, UVM_ALL_ON)
        `uvm_field_int(resp, UVM_ALL_ON)
    `uvm_object_utils_end

    function new(string name = "axi_transaction");
        super.new(name);
    endfunction

endclass