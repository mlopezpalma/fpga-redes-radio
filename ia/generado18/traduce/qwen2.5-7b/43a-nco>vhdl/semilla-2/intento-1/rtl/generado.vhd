library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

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
    type table_type is array (0 to (2**M)-1) of signed(A-2 downto 0);
    signal tabla : table_type;
    signal fase : unsigned(N-1 downto 0) := (others => '0');
    signal ps, pc : unsigned(P-1 downto 0);
    signal dir_s, dir_c : unsigned(M-1 downto 0);
    signal neg_s, neg_c : std_logic;
    signal ms, mc : signed(A-2 downto 0);
    signal ns, nc : std_logic;

begin
    -- Leer tabla del archivo .hex
    process is
        variable file_ptr : FILE := TEXTIO.open("tabla_cuarto.hex", TEXTIO.READ_MODE);
        variable line_ptr : LINE;
        variable value : unsigned(A-1 downto 0);
    begin
        while not endfile(file_ptr) loop
            readline(file_ptr, line_ptr);
            read(line_ptr, value);
            tabla(to_integer(unsigned(line_ptr.all(2 downto 3)))) <= to_signed(value, A-2);
        end loop;
        TEXTIO.close(file_ptr);
    end process;

    -- Etapa 1: Acumulador de fase
    process (clk)
    begin
        if rising_edge(clk) then
            if rst = '1' then
                fase <= (others => '0');
            else
                fase <= fase + to_unsigned(fcw(N-1 downto 0), N);
            end if;
        end if;
    end process;

    -- Etapa 2: Cuadrante y dirección del seno y del coseno
    ps <= fase(P-1 downto 0);
    pc <= ps + (1 << M);   -- cos(x) = sen(x + π/2)
    dir_s <= ps(M) ? not ps(M-1 downto 0) : ps(M-1 downto 0);  -- cuadrantes 1 y 3: espejo
    dir_c <= pc(M) ? not pc(M-1 downto 0) : pc(M-1 downto 0);
    neg_s <= ps(P-1);                          -- cuadrantes 2 y 3: negativo
    neg_c <= pc(P-1);

    -- Etapa 3: Lectura síncrona de la tabla (cabe en una BRAM)
    ms <= tabla(to_integer(unsigned(dir_s)));  mc <= tabla(to_integer(unsigned(dir_c)));
    ns <= neg_s;         nc <= neg_c;

    -- Etapa 4: Signo
    process (clk)
    begin
        if rising_edge(clk) then
            seno   <= ns ? -ms : ms;
            coseno <= nc ? -mc : mc;
        end if;
    end process;

end architecture Behavioral;
