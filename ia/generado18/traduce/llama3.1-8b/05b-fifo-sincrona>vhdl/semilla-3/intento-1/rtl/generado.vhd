library IEEE;
use IEEE.STD_LOGIC;
use IEEE.NUMERIC_STD.ALL;

entity fifo_sincrona is
  Generic (
    W       : natural := 8;           -- bits por palabra
    AW      : natural := 4            -- bits de dirección: 2^AW palabras
  );
  Port (
    clk     : in  STD_LOGIC;
    rst     : in  STD_LOGIC;
    esc     : in  STD_LOGIC;
    din     : in  STD_LOGIC_VECTOR (W-1 downto 0);
    lee     : in  STD_LOGIC;
    dout    : out STD_LOGIC_VECTOR (W-1 downto 0);
    valido  : out STD_LOGIC;
    llena   : out STD_LOGIC;
    vacia   : out STD_LOGIC;
    ocupacion: out STD_LOGIC_VECTOR (AW+1 downto 0)
  );
end fifo_sincrona;

architecture Behavioral of fifo_sincrona is
  type mem_t is array (natural range <>) of STD_LOGIC_VECTOR (W-1 downto 0);
  signal mem : mem_t(0 to (2**AW)-1);

  signal pe, pl : STD_LOGIC_VECTOR (AW+1 downto 0);
begin

  -- Ocupación de la memoria
  ocupacion <= std_logic_vector(unsigned(pe) - unsigned(pl));
  vacia     <= (pe = pl);
  llena     <= (pe = std_logic_vector(unsigned(pl) or '1'));

  -- Puerto de escritura
  process(clk)
  begin
    if rising_edge(clk) then
      if esc and not llena then
        mem(to_unsigned(unsigned(pe)(AW-1 downto 0), AW)) <= din;
      end if;
    end if;
  end process;

  -- Puerto de lectura
  process(clk)
  begin
    if rising_edge(clk) then
      if lee and not vacia then
        dout <= mem(to_unsigned(unsigned(pl)(AW-1 downto 0), AW));
      end if;
    end if;
  end process;

  -- Actualización de los punteros
  process(clk)
  begin
    if rising_edge(clk) then
      if rst then
        pe     <= (others => '0');
        pl     <= (others => '0');
        valido <= '0';
      else
        pe     <= std_logic_vector(unsigned(pe) + to_unsigned(1, AW+2));
        pl     <= std_logic_vector(unsigned(pl) + to_unsigned(1, AW+2));
        valido <= lee and not vacia;
      end if;
    end if;
  end process;

end Behavioral;

