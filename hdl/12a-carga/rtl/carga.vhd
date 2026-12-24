-- Carga de prueba para una placa (capítulo 12): misma entidad y mismo
-- comportamiento ciclo a ciclo que carga.v.
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity carga is
    generic (
        K      : positive := 4;        -- unidades
        W      : positive := 16;       -- bits de cada registro
        POLY   : natural  := 16#B400#; -- LFSR de Galois
        CICLOS : natural  := 300;      -- ciclos hasta parar (0 = nunca)
        SALTO  : positive := 1         -- la vecina de la unidad i es la i + SALTO
    );
    port (
        clk   : in  std_logic;
        rst   : in  std_logic;         -- síncrono, activo a nivel alto
        firma : out std_logic_vector(W - 1 downto 0);
        fin   : out std_logic
    );
end entity;

architecture rtl of carga is
    type banco_t is array (0 to K - 1) of unsigned(W - 1 downto 0);
    signal l, a, x : banco_t;
    signal cuenta  : unsigned(31 downto 0);
    signal en      : boolean;
    constant P     : unsigned(W - 1 downto 0) := to_unsigned(POLY, W);
begin
    en    <= CICLOS = 0 or cuenta /= CICLOS;
    firma <= std_logic_vector(x(K - 1));
    fin   <= '1' when CICLOS /= 0 and cuenta = CICLOS else '0';

    process (clk)
        variable previa : unsigned(W - 1 downto 0);
    begin
        if rising_edge(clk) then
            if rst = '1' then
                cuenta <= (others => '0');
                for i in 0 to K - 1 loop
                    l(i) <= to_unsigned(i + 1, W);
                    a(i) <= (others => '0');
                    x(i) <= (others => '0');
                end loop;
            elsif en then
                cuenta <= cuenta + 1;
                for i in 0 to K - 1 loop
                    if l(i)(0) = '1' then
                        l(i) <= shift_right(l(i), 1) xor P;
                    else
                        l(i) <= shift_right(l(i), 1);
                    end if;
                    a(i) <= a(i) + (l(i) xor l((i + SALTO) mod K));
                    if i = 0 then
                        previa := (others => '0');
                    else
                        previa := x(i - 1);
                    end if;
                    x(i) <= previa xor a(i);
                end loop;
            end if;
        end if;
    end process;
end architecture;
