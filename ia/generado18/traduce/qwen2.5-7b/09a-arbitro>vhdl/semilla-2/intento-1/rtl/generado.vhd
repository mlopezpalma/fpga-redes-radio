library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.numeric_std.ALL;
use std.textio.ALL;

entity arbitro is
    generic (
        N : integer := 4
    );
    port (
        clk : in std_logic;
        rst : in std_logic;                -- síncrono, activo alto
        req : in std_logic_vector(N-1 downto 0);    -- peticiones (nivel)
        gnt : out std_logic_vector(N-1 downto 0)    -- concesión registrada, un solo bit
    );
end entity arbitro;

architecture Behavioral of arbitro is
    constant PW : integer := ifthenelse(N > 1, log2ceil(N), 1);
    signal ptr : unsigned(PW-1 downto 0) := (others => '0');
    signal idx : unsigned(PW-1 downto 0);
    signal hay : std_logic := '0';
begin
    process(clk)
        file req_file : text open read_mode is "arbitro.hex";
        variable line_buffer : line;
        variable k, j : integer;
    begin
        if rising_edge(clk) then
            if rst = '1' then
                gnt <= (others => '0');
                ptr <= to_unsigned(0, PW);
            else
                gnt <= (others => '0');
                idx := 0;
                hay := '0';
                for k in N-1 downto 0 loop
                    j := to_integer(ptr) + k;
                    if j >= N then j := j - N; end if;
                    if req(j) = '1' then
                        idx := to_unsigned(j, PW);
                        hay := '1';
                    end if;
                end loop;
                if hay = '1' then
                    gnt(to_integer(idx)) <= '1';
                    ptr <= (to_unsigned(N-1, PW) downto 0 => ptr(ptr'length-1)) when idx = to_unsigned(N-1, PW) else idx + 1;
                end if;
            end if;
        end if;
    end process;

`ifdef FORMAL
    -- Invariante para la inducción: con N que no es potencia de dos, ptr
    -- tiene valores que no se alcanzan (p. ej. 5, 6 y 7 con N = 5).
    -- Tras el primer flanco (el de reset), nunca vale N o más.
    signal f_arrancado : std_logic := '0';
begin
    process(clk)
    begin
        if rising_edge(clk) then
            f_arrancado <= '1';
            assert ptr < to_unsigned(N, PW);
        end if;
    end process;
`endif

end architecture Behavioral;
