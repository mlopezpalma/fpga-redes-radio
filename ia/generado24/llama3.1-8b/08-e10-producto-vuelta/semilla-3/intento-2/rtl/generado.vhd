library IEEE;
use IEEE.STD_LOGIC;
use IEEE.NUMERIC_STD.ALL;

entity producto_vuelta is
    Generic (
        W : positive := 16; -- Ancho de la salida
        F : natural := 15  -- Número de bits de redondeo
    );
    Port (
        clk     : in STD_LOGIC;  -- Reloj
        rst     : in STD_LOGIC;  -- Reset
        a       : in SIGNED(W-1 downto 0);  -- Entrada A
        b       : in SIGNED(W-1 downto 0);  -- Entrada B
        y       : out SIGNED(W-1 downto 0);  -- Salida producto
        desb    : out STD_LOGIC          -- Indicador de desbordamiento
    );
end producto_vuelta;

architecture Behavioral of producto_vuelta is

begin

    process(clk)
        variable p : UNSIGNED(2 * W - 1 downto 0);
    begin
        if rising_edge(clk) then
            if rst = '1' then
                y <= (others => '0');
                desb <= '0';
            else
                -- Redondeo al par, latencia 2
                p := a * b;
                p(2 * W - F downto W + F) := to_unsigned(redondea_par(p(W + F), F), 2 * (F + 1));
                y <= p(W + F-1 downto 0);
                desb <= '1' when p(2 * W - 1 downto W + F) /= to_unsigned(0, 2 * (W + F)) else '0';
            end if;
        end if;
    end process;

end Behavioral;

function redondea_par(p : UNSIGNED; d : NATURAL) return UNSIGNED is
    variable q : UNSIGNED(d-1 downto 0);
    variable r : UNSIGNED(d-1 downto 0);
begin
    q := p(d-1 downto 0);
    r := p(d-1 downto 0) and (2 ** d - 1);
    if r > 2 ** (d-1) or (r = 2 ** (d-1) and q(0)) then
        return q + to_unsigned(1, d);
    else
        return q;
    end if;
end redondea_par;

architecture Behavioral of producto_vuelta is

begin

end Behavioral;
