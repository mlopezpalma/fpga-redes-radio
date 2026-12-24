library IEEE;
use IEEE.STD_LOGIC;
use IEEE.NUMERIC_STD.ALL;

entity nco is
    Generic (
        N : natural := 32;  -- bits del acumulador de fase
        P : natural := 12;  -- bits de fase que direccionan la tabla
        A : natural := 16   -- bits de la amplitud (con signo)
    );
    Port (
        clk      : in STD_LOGIC;
        rst      : in STD_LOGIC;
        fcw      : in unsigned(N-1 downto 0);     -- palabra de sintonía
        seno     : out signed(A-1 downto -A+1);
        coseno   : out signed(A-1 downto -A+1)
    );
end nco;

architecture Behavioral of nco is

    type tabla_t is array (natural range 0 to 2**(P-2)-1) of unsigned(A-2 downto 0);

    constant M : natural := P - 2;
    signal fase   : unsigned(N-1 downto 0) := (others => '0');
    signal ps     : unsigned(P-1 downto 0);
    signal pc     : unsigned(P-1 downto 0);
    signal dir_s  : unsigned(M-1 downto 0);
    signal dir_c  : unsigned(M-1 downto 0);
    signal neg_s  : STD_LOGIC;
    signal neg_c  : STD_LOGIC;

    type tabla_array_t is array (natural range 0 to 2**M-1) of unsigned(A-2 downto 0);

    constant tabla_path : string := "tabla_cuarto.hex";
    signal tabla       : tabla_array_t;

begin

    -- Lectura de la tabla
    process
        file archivo : text;
        variable linea : line;
    begin
        if not FILE_OPEN(archivo, tabla_path, READ_MODE) then
            assert false report "Error al abrir el archivo" & tabla_path severity failure;
        end if;

        for i in 0 to 2**M-1 loop
            readline(archivo, linea);
            tabla(i) := unsigned(to_unsigned(NSToBV(unsigned'range(A-2 downto 0)), A-2));
        end loop;

        close archivo;
    end process;

    -- Etapa 1: acumulador de fase
    process(clk)
    begin
        if rst = '1' then
            fase <= (others => '0');
        elsif rising_edge(clk) then
            fase <= std_logic_vector(unsigned(fase) + unsigned(fcw));
        end if;
    end process;

    -- Etapa 2: cuadrante y dirección del seno y del coseno
    ps <= fase(N-1 downto P);
    pc <= ps + (1 << M);

    dir_s <= (others => '0') when ps(M) = '1' else ps(M-1 downto 0);  -- cuadrantes 1 y 3: espejo
    dir_c <= (others => '0') when pc(M) = '1' else pc(M-1 downto 0);
    neg_s <= ps(P-1);                          -- cuadrantes 2 y 3: negativo
    neg_c <= pc(P-1);

    -- Etapa 3: lectura síncrona de la tabla (cabe en una BRAM)
    process(clk)
    begin
        if rising_edge(clk) then
            seno <= to_signed(unsigned'("0" & tabla(dir_s)), A+1) when not(neg_s) else -to_signed(unsigned'("0" & tabla(dir_s)), A+1);
            coseno <= to_signed(unsigned'("0" & tabla(dir_c)), A+1) when not(neg_c) else -to_signed(unsigned'("0" & tabla(dir_c)), A+1);
        end if;
    end process;

end Behavioral;
