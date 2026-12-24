library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity fifo_sincrona is
  generic (
    W : natural := 8;           -- bits por palabra
    AW : natural := 4            -- bits de dirección: 2^AW palabras
  );
  port (
    clk          : in std_logic;
    rst          : in std_logic;
    esc          : in std_logic;       -- escribe din (se ignora si llena)
    din           : in std_logic_vector(W-1 downto 0);
    lee           : in std_logic;       -- lee (se ignora si vacia)
    dout          : out std_logic_vector(W-1 downto 0);      -- el dato leído, un ciclo después
    valido        : out std_logic;    -- dout es nuevo en este ciclo
    llena         : out std_logic;
    vacia         : out std_logic;
    ocupacion     : out std_logic_vector(AW+1 downto 0)
  );
end fifo_sincrona;

architecture Behavioral of fifo_sincrona is

  type mem_t is array (natural range <>) of std_logic_vector(W-1 downto 0);

  signal mem : mem_t(0 to (2**AW)-1);
  signal pe, pl : unsigned(AW+1 downto 0);         -- punteros de escritura y lectura

begin

  llena <= '1' when pe = conv_unsigned'(x"FFFF" & pl(AW-1 downto 0)) else '0';
  vacia <= '1' when pe = pl else '0';

  process(clk)
  begin
    if rising_edge(clk) then
      if rst = '1' then
        pe     <= (others => '0');
        pl     <= (others => '0');
        valido <= '0';
      else
        pe     <= pe + to_unsigned(1, AW+2);
        pl     <= pl + to_unsigned(1, AW+2);
        valido <= lee;
      end if;
    end if;
  end process;

  process(clk)
    variable f : file_type;
    variable linea : line_type;
  begin
    if rising_edge(clk) then
      if rst = '0' and esc = '1' then
        readline(f, linea);
        for i in mem'range loop
          read(linea, mem(i));
        end loop;
      end if;
    end if;
  end process;

  process(clk)
  begin
    if rising_edge(clk) then
      if rst = '0' and lee = '1' then
        dout <= mem(conv_integer(pl(AW-1 downto 0)));
      end if;
    end if;
  end process;

  process(clk)
  begin
    if rising_edge(clk) then
      if rst = '0' then
        ocupacion <= pe - pl + to_unsigned(1, AW+2);
      else
        -- No se necesita hacer nada para mantener ocupación en sincronía.
      end if;
    end if;
  end process;

end Behavioral;
