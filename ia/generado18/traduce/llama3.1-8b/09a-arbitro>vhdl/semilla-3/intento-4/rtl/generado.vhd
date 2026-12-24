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
begin

    process(clk, rst)
        variable k : natural;
        variable idx_var : natural range 0 to N-1;   -- ganador (combinacional)
        variable hay_bool : boolean;                   -- alguna petición activa
    begin
        if rising_edge(clk) then
            if rst = '1' then
                gnt <= (others => '0');
                ptr <= (others => '0');
            else
                gnt <= (others => '0');

                hay_bool := false;

                for i in N-1 downto 0 loop
                    k := to_integer(unsigned(i));
                    idx_var := to_integer(ptr) + k;
                    if idx_var >= N then
                        idx_var := idx_var - N;
                    end if;

                    if req(idx_var) = '1' then
                        hay_bool := true;
                        gnt <= (others => '0');
                        gnt(to_integer(unsigned(i))) <= '1';
                        ptr <= ((idx_var = N-1) ? (others => '0') : idx_var + 1);
                        exit;
                    end if;
                end loop;

            end if;
        end if;
    end process;

end Behavioral;
