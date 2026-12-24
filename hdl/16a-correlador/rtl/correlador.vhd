-- 16a-correlador en VHDL-2008: la misma entidad y el mismo comportamiento
-- ciclo a ciclo que correlador.v. La tabla se calcula al elaborar.
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use ieee.math_real.all;

entity correlador is
    generic (
        LN : natural := 6;
        B  : natural := 8;
        W  : natural := 22
    );
    port (
        clk   : in  std_logic;
        rst   : in  std_logic;
        val   : in  std_logic;
        x     : in  signed(B - 1 downto 0);
        y     : out signed(W - 1 downto 0);
        listo : out std_logic
    );
end entity;

architecture rtl of correlador is
    constant N : natural := 2 ** LN;
    type tabla_t is array (0 to N - 1) of signed(B - 1 downto 0);

    -- c[k] = floor(120·cos(π·k²/N) + ½), la fórmula de modelo.py
    function hace_tabla return tabla_t is
        variable t : tabla_t;
        variable v : real;
    begin
        for k in 0 to N - 1 loop
            v := 120.0 * cos(MATH_PI * real(k * k) / real(N));
            t(k) := to_signed(integer(floor(v + 0.5)), B);
        end loop;
        return t;
    end function;
    constant ROM : tabla_t := hace_tabla;

    signal k          : unsigned(LN - 1 downto 0) := (others => '0');
    signal c1, x1     : signed(B - 1 downto 0);
    signal v1, u1     : std_logic := '0';
    signal p2         : signed(2 * B - 1 downto 0);
    signal v2, u2     : std_logic := '0';
    signal prim       : std_logic := '1';
    signal acc        : signed(W - 1 downto 0) := (others => '0');
    signal listo_r    : std_logic := '0';
begin
    process (clk)
    begin
        if rising_edge(clk) then
            -- etapa 1
            if val = '1' then
                c1 <= ROM(to_integer(k));
                x1 <= x;
            end if;
            -- etapa 2
            p2 <= c1 * x1;
            if rst = '1' then
                k <= (others => '0');
                v1 <= '0';
                v2 <= '0';
                u2 <= '0';
                prim <= '1';
                listo_r <= '0';
                acc <= (others => '0');
            else
                v1 <= val;
                if val = '1' then
                    u1 <= '1' when k = N - 1 else '0';
                    k <= k + 1;
                end if;
                v2 <= v1;
                u2 <= v1 and u1;
                -- etapa 3
                listo_r <= v2 and u2;
                if v2 = '1' then
                    if prim = '1' then
                        acc <= resize(p2, W);
                    else
                        acc <= acc + resize(p2, W);
                    end if;
                    prim <= u2;
                end if;
            end if;
        end if;
    end process;
    y <= acc;
    listo <= listo_r;
end architecture;
