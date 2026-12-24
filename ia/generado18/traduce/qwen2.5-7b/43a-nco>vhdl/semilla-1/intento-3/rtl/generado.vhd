library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity nco is
  generic (
    N : integer := 32;  -- bits del acumulador de fase
    P : integer := 12;  -- bits de fase que direccionan la tabla
    A : integer := 16   -- bits de la amplitud (con signo)
  );
  port (
    clk : in std_logic;
    rst : in std_logic;
    fcw : in signed((N-1) downto 0);
    seno : out signed((A-1) downto 0);
    coseno : out signed((A-1) downto 0)
  );
end entity nco;

architecture Behavioral of nco is
  constant M : integer := P - 2;
  type table_type is array (0 to (2**M)-1) of signed(A-2 downto 0);
  signal tabla : table_type;

  -- Etapa 1: acumulador de fase
  signal phase_reg : unsigned(N-1 downto 0);

  -- Etapa 2: cuadrante y dirección del seno y del coseno
  signal ps, pc : signed((N-1) downto 0);
  signal dir_s_reg, dir_c_reg : std_logic_vector(M-1 downto 0);
  signal neg_s_reg, neg_c_reg : std_logic;

  -- Etapa 3: lectura síncrona de la tabla
  signal ms, mc : signed(A-2 downto 0);

begin
  -- Léela del mismo fichero .hex con std.textio.
  process
    file tab_file : text open read_mode is "tabla_cuarto.hex";
    variable line_in : line;
    variable value : signed(A-2 downto 0);
  begin
    while not endfile(tab_file) loop
      readline(tab_file, line_in);
      read(line_in, value);
      tabla(to_integer(unsigned(line_in(1 to M)))) <= value;
    end loop;
  end process;

  -- etapa 1: acumulador de fase
  phase : process (clk)
  begin
    if rising_edge(clk) then
      if rst = '1' then
        phase_reg <= (others => '0');
      else
        phase_reg <= phase_reg + fcw;
      end if;
    end if;
  end process;

  -- etapa 2: cuadrante y dirección del seno y del coseno
  ps <= to_signed(phase_reg(N-1 downto N-P), N);
  pc <= ps + to_signed(2**(M-1), N);

  dir_s : process (ps, M)
  begin
    if ps(M) = '1' then
      dir_s_reg <= "0" & not ps(M-1 downto 0);
    else
      dir_s_reg <= "0" & ps(M-1 downto 0);
    end if;
  end process;

  dir_c : process (pc, M)
  begin
    if pc(M) = '1' then
      dir_c_reg <= "0" & not pc(M-1 downto 0);
    else
      dir_c_reg <= "0" & pc(M-1 downto 0);
    end if;
  end process;

  neg_s : process (ps, N)
  begin
    neg_s_reg <= ps(N-P);
  end process;

  neg_c : process (pc, N)
  begin
    neg_c_reg <= pc(N-P);
  end process;

  -- etapa 3: lectura síncrona de la tabla
  ms <= tabla(to_integer(unsigned(dir_s_reg)));
  mc <= tabla(to_integer(unsigned(dir_c_reg)));

  -- etapa 4: signo
  seno <= signed("0" & ms) when neg_s_reg = '0' else -signed("0" & ms);
  coseno <= signed("0" & mc) when neg_c_reg = '0' else -signed("0" & mc);

end architecture Behavioral;
