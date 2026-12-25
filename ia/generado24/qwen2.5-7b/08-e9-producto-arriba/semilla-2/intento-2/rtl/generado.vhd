library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity producto_arriba is
    generic (
        W : positive := 16;
        F : positive := 15
    );
    port (
        clk   : in std_logic;
        rst   : in std_logic;
        a     : in signed(W-1 downto 0);
        b     : in signed(W-1 downto 0);
        y     : out signed(W-1 downto 0)
    );
end entity producto_arriba;

architecture behavioral of producto_arriba is
begin
    process(clk, rst)
    begin
        if rst = '1' then
            y <= (others => '0');
        elsif rising_edge(clk) then
            y   <= resize((a * b + (1 << (F - 1))) >> F, W);
        end if;
    end process;
end architecture behavioral;

entity producto_arriba_verilog is
    generic (
        W : integer = 16;
        F : integer = 15
    );
    port (
        clk   : in bit;
        rst   : in bit;
        a     : in signed(W-1:0);
        b     : in signed(W-1:0);
        y     : out signed(W-1:0)
    );
end entity producto_arriba_verilog;

architecture behavioral of producto_arriba_verilog is
begin
    always @(posedge clk or posedge rst) begin
        if (rst == 1'b1) then
            y <= 0;
        else
            y   <= {a * b + (1 << (F - 1)), F} >> F;
        end if;
    end
end architecture behavioral;
