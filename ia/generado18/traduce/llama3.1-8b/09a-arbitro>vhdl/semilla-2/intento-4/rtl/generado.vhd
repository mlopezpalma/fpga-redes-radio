library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity arbitro is
    generic (
        N : natural := 4 -- número de peticionarios
    );
    port (
        clk     : in std_logic;         -- reloj
        rst     : in std_logic;          -- síncrono, activo alto
        req     : in std_logic_vector(N-1 downto 0);  -- peticiones (nivel)
        gnt     : out std_logic_vector(N-1 downto 0)  -- concesión registrada, un solo bit
    );
end arbitro;

architecture Behavioral of arbitro is

    type t_estado is record
        ptr         : natural range 0 to N-1;
        idx         : natural range 0 to N-1;
        hay         : boolean;
    end record;

    signal estado_actual, estado_siguiente : t_estado;

begin

    -- Busca desde ptr+N-1 hasta ptr: la última asignación (k = 0) manda.
    proceso_busqueda: process(req)
        variable k, j : natural;
    begin
        estado_siguiente.idx := 0;
        estado_siguiente.hay := false;
        for k in N-1 downto 0 loop
            j := estado_siguiente.ptr + k;
            if j >= N then
                j := j - N;              -- módulo N sin divisor
            end if;
            if req(j) then
                estado_siguiente.idx := j;
                estado_siguiente.hay := true;
            end if;
        end loop;
    end process proceso_busqueda;

    -- Proceso de sincronización del reloj
    proceso_clock: process(clk)
    begin
        if rising_edge(clk) then
            if rst = '1' then
                gnt <= (others => '0');
                estado_actual.ptr := 0;
                estado_actual.idx := 0;
                estado_actual.hay := false;
            else
                gnt <= (others => '0');
                if estado_siguiente.hay then
                    gnt(estado_siguiente.idx) <= '1';
                    if estado_siguiente.idx = N - 1 then
                        estado_actual.ptr := 0;
                    else
                        estado_actual.ptr := estado_siguiente.idx + 1;
                    end if;
                end if;
            end if;
        end if;
    end process proceso_clock;

end Behavioral;
