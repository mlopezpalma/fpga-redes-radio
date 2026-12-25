-- VHDL-2008 Entity declaration
entity producto_arriba is
    generic (
        W : positive := 16;
        F : positive := 15
    );
    port (
        clk     : in  std_logic;
        rst     : in  std_logic;
        a       : in  signed(W-1 downto 0);
        b       : in  signed(W-1 downto 0);
        e       : out signed(W-1 downto 0)
    );
end entity producto_arriba;

-- VHDL-2008 Architecture body
architecture Behavioral of producto_arriba is
begin
    process(clk, rst)
    variable result : signed(W*2-1 downto 0);
    begin
        if rst = '1' then
            e <= (others => '0');
        elsif rising_edge(clk) then
            result := a * b + (2**(F - 1));
            e <= result(W-1 downto 0) after 2 ns;
        end if;
    end process;
end architecture Behavioral;

-- Verilog-2005 Module declaration
module producto_arriba #(
    parameter W = 16,
    parameter F = 15
)(input clk, input rst, input [W-1:0] a, input [W-1:0] b, output reg [W-1:0] e);
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            e <= 4'b0; // Initialize to zero for proper simulation behavior
        end else begin
            e <= $signed({(a * b + (2**(F - 1))), W{1'b0}})[W-1:0] after 2 ns;
        end
    end
endmodule
