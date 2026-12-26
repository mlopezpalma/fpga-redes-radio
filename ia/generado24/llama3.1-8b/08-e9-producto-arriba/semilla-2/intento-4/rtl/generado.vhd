library IEEE;
use IEEE.STD_LOGIC;
use IEEE.NUMERIC_STD.ALL;

entity producto_arriba is
    Generic (
        W : positive := 16; -- Ancho del resultado
        F : positive := 15 -- Número de bits de redondeo
    );
    Port (
        clk : in STD_LOGIC;
        rst : in STD_LOGIC;
        a   : in SIGNED(W-1 downto 0); -- Primer operando (signed)
        b   : in SIGNED(W-1 downto 0); -- Segundo operando (signed)
        y   : out SIGNED(W-1 downto 0)  -- Resultado (signed, registrado)
    );
end producto_arriba;

architecture Behavioral of producto_arriba is
    signal r : SIGNED(W-1 downto 0);
begin
    process(clk)
    begin
        if rising_edge(clk) then
            if rst = '1' then
                y <= (others => '0');
            else
                -- Redondeo hacia arriba
                r <= a * b + (1 shl F);
                -- Saturación a W bits
                y <= satura(r, W);
            end if;
        end if;
    end process;

end Behavioral;

function satura(q : in SIGNED; w : in positive) return SIGNED is
begin
    if q < -(1 shl (w-1)) then
        return -(1 shl (w-1));
    elsif q > ((1 shl (w-1))-1) then
        return (1 shl (w-1))-1;
    else
        return q;
    end if;
end function satura;

architecture Behavioral of producto_arriba is -- Declaración de la arquitectura
begin
    process(clk)
    begin
        if rising_edge(clk) then
            if rst = '1' then
                y <= (others => '0');
            else
                -- Redondeo hacia arriba
                r <= a * b + (1 shl F);
                -- Saturación a W bits
                y <= satura(r, W);
            end if;
        end if;
    end process;
end Behavioral;
