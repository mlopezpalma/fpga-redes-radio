library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use std.textio.all;

entity nco is
    generic (
        N      : natural := 32;   -- bits del acumulador de fase
        P      : natural := 12;   -- bits de fase que direccionan la tabla
        A      : natural := 16     -- bits de la amplitud (con signo)
    );
    port (
        clk         : in std_logic;
        rst         : in std_logic;
        fcw         : in signed(N-1 downto 0);   -- palabra de sintonía
        seno        : out signed(A-1 downto 0);
        coseno      : out signed(A-1 downto 0)
    );
end nco;

architecture behavioral of nco is

    type tabla_t is array (natural range <>) of signed(A-2 downto 0);

    signal fase     : unsigned(N-1 downto 0) := to_unsigned(0, N);
    signal ps       : unsigned(P-1 downto 0);
    signal pc       : unsigned(P-1 downto 0);
    signal dir_s    : signed(M-1 downto 0);
    signal dir_c    : signed(M-1 downto 0);
    signal neg_s    : std_logic;
    signal neg_c    : std_logic;

    signal ms, mc   : signed(A-2 downto 0);
    signal ns, nc  : std_logic;

    type tabla_array_t is array (natural range <>) of tabla_t;

    constant M : natural := P - 2;
    constant num_entries : natural := (1 << M) - 1;

    impure function read_hex_file(file_name : string) return tabla_array_t is
        file f           : text open READ_MODE is file_name;
        variable line    : line;
        variable tabla   : tabla_array_t(0 to num_entries);
        variable i       : natural := 0;
    begin
        while not endfile(f) loop
            read_line(line, f);
            if line'length > 1 then
                for j in A-2 downto 0 loop
                    tabla(i)(j) := signed(line(j));
                end loop;
                i := i + 1;
            end if;
        end loop;
        return tabla;
    exception
        when others => return tabla_array_t(0 to num_entries);
    end function;

begin

    -- etapa 1: acumulador de fase
    process(clk)
    begin
        if rising_edge(clk) then
            if rst = '1' then
                fase <= (others => '0');
            else
                fase <= unsigned(fcw) + fase;
            end if;
        end if;
    end process;

    -- etapa 2: cuadrante y dirección del seno y del coseno
    ps <= fase(N-1 downto P);
    pc <= ps + (1 << M);

    with ps(M) select dir_s <= signed(ps(M-1 downto 0)) when '0',
                                  -signed(ps(M-1 downto 0)) when others;

    with pc(M) select dir_c <= signed(pc(M-1 downto 0)) when '0',
                                  -signed(pc(M-1 downto 0)) when others;

    neg_s <= ps(P-1);
    neg_c <= pc(P-1);

    -- etapa 3: lectura síncrona de la tabla (cabe en una BRAM)
    process(clk)
    begin
        if rising_edge(clk) then
            ms <= tabla(dir_s)(A-2 downto 0);
            mc <= tabla(dir_c)(A-2 downto 0);

            ns <= neg_s;
            nc <= neg_c;
        end if;
    end process;

    -- etapa 4: signo
    process(clk)
    begin
        if rising_edge(clk) then
            seno   <= signed(ns & ms);
            coseno <= signed(nc & mc);
        end if;
    end process;

    tabla <= read_hex_file("tabla_cuarto.hex");
end behavioral;
