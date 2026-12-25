library IEEE;
use IEEE.STD_LOGIC;
use IEEE.NUMERIC_STD.ALL;

entity producto_arriba is
    Generic (
        W  : positive := 16;  -- Ancho del producto (bits)
        F  : positive := 15   -- Número de bits para el redondeo hacia arío
    );
    Port (
        clk     : in STD_LOGIC;
        rst     : in STD_LOGIC;
        a       : in SIGNED(W-1 downto 0);
        b       : in SIGNED(W-1 downto 0);
        y       : out SIGNED(W-1 downto 0)
    );
end producto_arriba;

architecture Behavioral of producto_arriba is
    signal y_reg   : SIGNED(W-1 downto 0);  -- Producto registrado
begin

    process(clk) begin
        if rising_edge(clk) then
            if rst = '1' then
                y <= (others => '0');
            else
                -- Redondeo hacia arío
                y_reg <= satura((a * b + to_unsigned(1, W)), W);
                y <= y_reg;
            end if;
        end if;
    end process;

end Behavioral;

function satura(q : in SIGNED; w : positive) return SIGNED is
begin
    if q > (to_signed(1 << (w - 1), w)) then
        return to_signed((1 << (w-1)), W) - 2 ** (W-1);
    elsif q < -(to_signed(1 << (w - 1), w)) then
        return to_signed(-(1 << (w-1)), W);
    else
        return q;
    end if;
end function satura;

