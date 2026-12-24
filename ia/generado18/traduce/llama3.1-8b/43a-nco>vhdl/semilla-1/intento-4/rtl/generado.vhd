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

begin

    -- Lectura de la tabla
    proceso_leer_tabla : process
        variable file_archivo : FILE OF HEXINT;
        variable linea : LINE;
        variable valor : STD_LOGIC_VECTOR(7 downto 0);
    begin
        if not open(file_archivo, "tabla_cuarto.hex") then
            report "Error al abrir el archivo de tabla" severity failure;
        end if;

        for i in 0 to (1 << M) - 1 loop
            readline(file_archivo, linea);
            read(linea, valor);
            tabla(i) := to_signed(unsigned(valor), A-2+1);
        end loop;

        close(file_archivo);
    end process proceso_leer_tabla;

    -- Etapa 1: acumulador de fase
    proceso_acumulador_fase : process(clk)
    begin
        if rising_edge(clk) then
            if rst = '1' then
                fase <= (others => '0');
            else
                fase <= unsigned(fcw) + fase;
            end if;
        end if;
    end process proceso_acumulador_fase;

    -- Etapa 2: cuadrante y dirección del seno y del coseno
    proceso_cuadrantes : process(clk)
    begin
        if rising_edge(clk) then
            ps <= fase(N-1 downto P);
            pc <= ps + (1 << M);
        end if;
    end process proceso_cuadrantes;

    -- Etapa 3: lectura síncrona de la tabla
    proceso_leer_tabla_sincrona : process(clk)
    begin
        if rising_edge(clk) then
            tabla <= ps(M) ? not(ps(M-1 downto 0)) : ps(M-1 downto 0);
        end if;
    end process proceso_leer_tabla_sincrona;

    -- Etapa 4: signo
    proceso_signo : process(clk)
    begin
        if rising_edge(clk) then
            seno   <= signed(ps);
            coseno <= signed(pc);
        end if;
    end process proceso_signo;

end Behavioral;
