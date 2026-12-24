library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;
use std.textio.all;

entity nco is
    generic (
        N : integer := 32;  -- bits del acumulador de fase
        P : integer := 12;  -- bits de fase que direccionan la tabla
        A : integer := 16   -- bits de la amplitud (con signo)
    );
    port (
        clk : in std_logic;
        rst : in std_logic;
        fcw : in signed(N-1 downto 0);
        seno : out signed(A-1 downto 0);
        coseno : out signed(A-1 downto 0)
    );
end entity nco;

architecture Behavioral of nco is
    constant M : integer := P - 2;
    signal fase : unsigned(N-1 downto 0) := (others => '0');
    type tabla_type is array(0 to 2**(M)-1) of signed(A-2 downto 0);
    signal tabla : tabla_type;
    signal ps, pc : unsigned(P-1 downto 0);
    signal dir_s, dir_c : unsigned(M-1 downto 0);
    signal neg_s, neg_c : std_logic;
begin
    -- Lectura de la tabla desde un archivo .hex
    process
        variable file_line : line;
        file tabla_file : text open read_mode is "tabla_cuarto.hex";
    begin
        if not endfile(tabla_file) then
            for i in 0 to 2**(M)-1 loop
                readline(tabla_file, file_line);
                read(file_line, tabla(i));
            end loop;
        end if;
        wait;
    end process;

    -- Etapa 1: Acumulador de fase
    process(clk)
    begin
        if rising_edge(clk) then
            if rst = '1' then
                fase <= (others => '0');
            else
                fase <= fase + unsigned(fcw);
            end if;
        end if;
    end process;

    -- Etapa 2: Cuadrante y dirección del seno y del coseno
    ps <= fase(N-1 downto P-1);
    pc <= ps + (unsigned(1) << M);   -- cos(x) = sen(x + π/2)
    dir_s <= not(ps(M)) when ps(M-1 downto 0) /= "00" else ps(M-1 downto 0);  -- cuadrantes 1 y 3: espejo
    dir_c <= not(pc(M)) when pc(M-1 downto 0) /= "00" else pc(M-1 downto 0);
    neg_s <= ps(P-1);                          -- cuadrantes 2 y 3: negativo
    neg_c <= pc(P-1);

    -- Etapa 3: Lectura síncrona de la tabla (cabe en una BRAM)
    process(clk)
    begin
        if rising_edge(clk) then
            seno <= signed(neg_s & tabla(to_integer(dir_s)));
            coseno <= signed(neg_c & tabla(to_integer(dir_c)));
        end if;
    end process;

end architecture Behavioral;
