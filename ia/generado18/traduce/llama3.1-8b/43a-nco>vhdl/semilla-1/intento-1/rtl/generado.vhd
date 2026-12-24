library IEEE;
use IEEE.STD_LOGIC;
use IEEE.NUMERIC_STD.ALL;

entity nco is
    Generic (
        N : integer := 32; -- bits del acumulador de fase
        P : integer := 12; -- bits de fase que direccionan la tabla
        A : integer := 16   -- bits de la amplitud (con signo)
    );
    Port (
        clk     : in  STD_LOGIC;
        rst     : in  STD_LOGIC;
        fcw     : in  STD_LOGIC_VECTOR(N-1 downto 0); -- palabra de sintonía
        seno    : out signed(A-1 downto -A+1);
        coseno  : out signed(A-1 downto -A+1)
    );
end nco;

architecture Behavioral of nco is

    constant M : integer := P - 2;
    type tabla_t is array (0 to (1 << M) - 1) of signed(A-2 downto -A+2);
    signal tabla : tabla_t;
    signal fase : unsigned(N-1 downto 0);
    signal ps, pc : unsigned(P-1 downto 0);
    signal dir_s, dir_c : unsigned(M-1 downto 0);
    signal neg_s, neg_c : STD_LOGIC;
    signal ms, mc : signed(A-2 downto -A+2);
    signal ns, nc : STD_LOGIC;

begin

    -- Lectura de la tabla
    file_archivo : file of hexadecimal is "tabla_cuarto.hex";
    proceso_leer_tabla : process
        variable f : file_open;
        variable linea : line;
        variable valor : std_logic_vector(7 downto 0);
    begin
        if not file_open(f, file_archivo) then
            report "Error al abrir el archivo de tabla" severity failure;
        end if;

        while not endfile(file_archivo) loop
            readline(file_archivo, linea);
            read(linea, valor);
            tabla(to_unsigned(16#0F#, M)) <= to_signed(unsigned(valor), A-2+1);
            for i in 1 to (1 << M)-1 loop
                readline(file_archivo, linea);
                read(linea, valor);
                tabla(i) <= to_signed(unsigned(valor), A-2+1);
            end loop;
        end loop;

        file_close(f);
    end process proceso_leer_tabla;

    -- Etapa 1: acumulador de fase
    proceso_acumulador_fase : process(clk)
    begin
        if rising_edge(clk) then
            if rst = '1' then
                fase <= (others => '0');
            else
                fase <= fase + unsigned(fcw);
            end if;
        end if;
    end process proceso_acumulador_fase;

    -- Etapa 2: cuadrante y dirección del seno y del coseno
    proceso_cuadrantes : process(clk)
    begin
        if rising_edge(clk) then
            ps <= fase(N-1 downto P);
            pc <= ps + (1 << M);

            dir_s <= ps(M) ? not(ps(M-1 downto 0)) : ps(M-1 downto 0);
            dir_c <= pc(M) ? not(pc(M-1 downto 0)) : pc(M-1 downto 0);

            neg_s <= ps(P-1);
            neg_c <= pc(P-1);
        end if;
    end process proceso_cuadrantes;

    -- Etapa 3: lectura síncrona de la tabla
    proceso_leer_tabla_sincrona : process(clk)
    begin
        if rising_edge(clk) then
            ms <= tabla(dir_s);
            mc <= tabla(dir_c);

            ns <= neg_s;
            nc <= neg_c;
        end if;
    end process proceso_leer_tabla_sincrona;

    -- Etapa 4: signo
    proceso_signo : process(clk)
    begin
        if rising_edge(clk) then
            seno   <= ns ? -signed({1'b0, ms}) : signed({1'b0, ms});
            coseno <= nc ? -signed({1'b0, mc}) : signed({1'b0, mc});
        end if;
    end process proceso_signo;

end Behavioral;
