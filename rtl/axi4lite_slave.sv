// axi4lite_slave.sv
// Simple AXI4-Lite slave: 4 x 32-bit read/write registers
// Addresses: 0x00, 0x04, 0x08, 0x0C  (word-aligned, 2 LSBs of addr ignored)

module axi4lite_slave #(
    parameter ADDR_WIDTH = 8,   // wider than needed so out-of-range addrs are testable
    parameter DATA_WIDTH = 32
) (
    input  logic                    ACLK,
    input  logic                    ARESETN,

    // Write address channel
    input  logic [ADDR_WIDTH-1:0]   AWADDR,
    input  logic                    AWVALID,
    output logic                    AWREADY,

    // Write data channel
    input  logic [DATA_WIDTH-1:0]   WDATA,
    input  logic [(DATA_WIDTH/8)-1:0] WSTRB,
    input  logic                    WVALID,
    output logic                    WREADY,

    // Write response channel
    output logic [1:0]              BRESP,
    output logic                    BVALID,
    input  logic                    BREADY,

    // Read address channel
    input  logic [ADDR_WIDTH-1:0]   ARADDR,
    input  logic                    ARVALID,
    output logic                    ARREADY,

    // Read data channel
    output logic [DATA_WIDTH-1:0]   RDATA,
    output logic [1:0]              RRESP,
    output logic                    RVALID,
    input  logic                    RREADY
);

    // AXI4-Lite response codes
    localparam [1:0] RESP_OKAY   = 2'b00;
    localparam [1:0] RESP_SLVERR = 2'b10;

    // 4 x 32-bit register bank
    logic [DATA_WIDTH-1:0] regs [0:3];

    // ---------------- Write Address Channel ----------------
    logic aw_en;
    logic [ADDR_WIDTH-1:0] awaddr_latched;

    always_ff @(posedge ACLK or negedge ARESETN) begin
        if (!ARESETN) begin
            AWREADY <= 1'b0;
            aw_en   <= 1'b1;
            awaddr_latched <= '0;
        end else begin
            if (~AWREADY && AWVALID && WVALID && aw_en) begin
                AWREADY <= 1'b1;
                aw_en   <= 1'b0;
                awaddr_latched <= AWADDR;
            end else if (BREADY && BVALID) begin
                aw_en   <= 1'b1;
                AWREADY <= 1'b0;
            end else begin
                AWREADY <= 1'b0;
            end
        end
    end

    // ---------------- Write Data Channel ----------------
    always_ff @(posedge ACLK or negedge ARESETN) begin
        if (!ARESETN) begin
            WREADY <= 1'b0;
        end else begin
            if (~WREADY && WVALID && AWVALID && aw_en)
                WREADY <= 1'b1;
            else
                WREADY <= 1'b0;
        end
    end

    // ---------------- Register Write Logic ----------------
    // A valid address must have bits [3:2] select one of the 4 regs
    // AND every bit above bit 3 must be zero (else it's out of range).
    logic addr_valid_w;
    assign addr_valid_w = (awaddr_latched[ADDR_WIDTH-1:4] == '0);

    integer i;
    always_ff @(posedge ACLK or negedge ARESETN) begin
        if (!ARESETN) begin
            for (i = 0; i < 4; i = i + 1)
                regs[i] <= '0;
        end else if (AWREADY && AWVALID && WREADY && WVALID) begin
            if (addr_valid_w) begin
                for (i = 0; i < DATA_WIDTH/8; i = i + 1) begin
                    if (WSTRB[i])
                        regs[awaddr_latched[3:2]][i*8 +: 8] <= WDATA[i*8 +: 8];
                end
            end
        end
    end

    // ---------------- Write Response Channel ----------------
    always_ff @(posedge ACLK or negedge ARESETN) begin
        if (!ARESETN) begin
            BVALID <= 1'b0;
            BRESP  <= RESP_OKAY;
        end else if (AWREADY && AWVALID && WREADY && WVALID && ~BVALID) begin
            BVALID <= 1'b1;
            BRESP  <= addr_valid_w ? RESP_OKAY : RESP_SLVERR;
        end else if (BREADY && BVALID) begin
            BVALID <= 1'b0;
        end
    end

    // ---------------- Read Address Channel ----------------
    logic [ADDR_WIDTH-1:0] araddr_latched;

    always_ff @(posedge ACLK or negedge ARESETN) begin
        if (!ARESETN) begin
            ARREADY <= 1'b0;
            araddr_latched <= '0;
        end else begin
            if (~ARREADY && ARVALID && ~RVALID) begin
                ARREADY <= 1'b1;
                araddr_latched <= ARADDR;
            end else begin
                ARREADY <= 1'b0;
            end
        end
    end

    // ---------------- Read Data Channel ----------------
    logic addr_valid_r;
    assign addr_valid_r = (araddr_latched[ADDR_WIDTH-1:4] == '0);

    always_ff @(posedge ACLK or negedge ARESETN) begin
        if (!ARESETN) begin
            RVALID <= 1'b0;
            RRESP  <= RESP_OKAY;
            RDATA  <= '0;
        end else if (ARREADY && ARVALID && ~RVALID) begin
            RVALID <= 1'b1;
            RRESP  <= addr_valid_r ? RESP_OKAY : RESP_SLVERR;
            RDATA  <= addr_valid_r ? regs[araddr_latched[3:2]] : '0;
        end else if (RREADY && RVALID) begin
            RVALID <= 1'b0;
        end
    end

endmodule
