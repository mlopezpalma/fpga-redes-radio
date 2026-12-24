library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;
use STD.TEXTIO.ALL;

entity arbitro is
    generic (
        N : integer := 4
    );
    port (
        clk   : in  std_logic;
        rst   : in  std_logic;                -- síncrono, activo alto
        req   : in  std_logic_vector(N-1 downto 0);    -- peticiones (nivel)
        gnt   : out std_logic_vector(N-1 downto 0)     -- concesión registrada, un solo bit
    );
end arbitro;

architecture Behavioral of arbitro is

    constant PW : integer := ifthenelse(N > 1, log2ceil(N), 1);

    signal ptr : unsigned(PW-1 downto 0);
    signal idx : unsigned(PW-1 downto 0);
    signal hay : std_logic := '0';

begin

    -- Busca desde ptr+N-1 hasta ptr: la última asignación (k = 0) manda.
    process(req)
        variable k, j : integer;
    begin
        idx <= to_unsigned(0, PW);
        hay <= '0';
        for k in N-1 downto 0 loop
            j := to_integer(ptr + k);
            if j >= N then j := j - N; end if;
            if req(j) = '1' then
                idx <= to_unsigned(j, PW);
                hay := '1';
            end if;
        end loop;
    end process;

    -- Proceso principal
    process(clk)
    begin
        if rising_edge(clk) then
            if rst = '1' then
                gnt <= (others => '0');
                ptr <= to_unsigned(0, PW);
            else
                gnt <= (others => '0');
                if hay = '1' then
                    gnt(to_integer(idx)) <= '1';
                    ptr <= std_logic_vector(unsigned(idx) + 1 when idx < N-1 else to_unsigned(0, PW));
                end if;
            end if;
        end if;
    end process;

end Behavioral;
