library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

entity producto_vuelta is
    generic (
        W : positive := 16;
        F : natural := 15
    );
    port (
        clk, rst : in std_logic;
        a, b     : in signed(W-1 downto 0);
        y        : out signed(W-1 downto 0);
        desb     : out std_logic
    );
end entity producto_vuelta;

architecture Behavioral of producto_vuelta is
begin
    process(clk)
    begin
        if rising_edge(clk) then
            if rst = '1' then
                y <= (others => '0');
                desb <= '0';
            else
                -- Calcular el producto con redondeo al par
                declare
                    prod : unsigned((2*W)-1 downto 0);
                begin
                    prod := resize(unsigned(a) * unsigned(b), (2*W));
                    if prod > 2**(2*W-1)-1 then
                        y <= to_signed((prod - 2**W)/2, W);
                        desb <= '1';
                    else
                        y <= to_signed(prod/2, W);
                        desb <= '0';
                    end if;
                end declare;
            end if;
        end if;
    end process;
end architecture Behavioral;

module producto_vuelta(
    input clk,
    input rst,
    input [W-1:0] a,
    input [W-1:0] b,
    output reg [W-1:0] y,
    output reg desb
);
parameter W = 16;
parameter F = 15;

always @(posedge clk or posedge rst) begin
    if (rst) begin
        y <= 0;
        desb <= 0;
    end else begin
        unsigned prod = $signed(a) * $signed(b);
        if (prod > 2**(2*W-1)-1) begin
            y <= (prod - 2**W)/2;
            desb <= 1;
        end else begin
            y <= prod/2;
            desb <= 0;
        end
    end
end
