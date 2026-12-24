library IEEE;
use IEEE.STD_LOGIC;
use IEEE.NUMERIC_STD.ALL;

entity arbitro is
    Generic (
        N : natural := 4;  -- número de peticionarios
        PW : natural range 1 to N := (N > 1) ? std_logic_vector'high(N-1 downto 0)'length - 1 else 1);
    Port (
        clk : in STD_LOGIC;
        rst : in STD_LOGIC;  -- síncrono, activo alto
        req : in STD_LOGIC_VECTOR (N-1 downto 0);  -- peticiones (nivel)
        gnt : out STD_LOGIC_VECTOR (N-1 downto 0)  -- concesión registrada, un solo bit
    );
end arbitro;

architecture Behavioral of arbitro is
    signal ptr : unsigned(PW-1 downto 0);  -- quién tiene ahora la prioridad
    signal idx : natural range 0 to N-1;   -- ganador (combinacional)
    signal hay : boolean;                   -- alguna petición activa
begin

    process(clk, rst)
        variable k : natural;
    begin
        if rising_edge(clk) then
            if rst = '1' then
                gnt <= (others => '0');
                ptr <= (others => '0');
            else
                gnt <= (others => '0');

                hay := false;

                for i in N-1 downto 0 loop
                    k := to_integer(unsigned(i));
                    idx := ptr + k;
                    if idx >= unsigned(N) then
                        idx := idx - unsigned(N);
                    end if;

                    if req(idx) = '1' then
                        hay := true;
                        gnt <= (others => '0');
                        gnt(idx) <= '1';
                        ptr <= ((idx = N-1) ? to_unsigned(0, PW) : idx + 1);
                        exit;
                    end if;
                end loop;

            end if;
        end if;
    end process;

end Behavioral;
