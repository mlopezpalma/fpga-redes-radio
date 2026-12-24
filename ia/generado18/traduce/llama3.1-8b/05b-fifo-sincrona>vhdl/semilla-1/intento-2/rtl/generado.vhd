library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use std.textio.all;

entity fifo_sincrona is
  generic (
    W      : natural := 8;          -- bits por palabra
    AW     : natural := 4            -- bits de dirección: 2^AW palabras
  );
  port (
    clk       : in  std_logic;
    rst       : in  std_logic;
    esc       : in  std_logic;       -- escribe din (se ignora si llena)
    din        : in  std_logic_vector(W-1 downto 0);
    lee       : in  std_logic;       -- lee (se ignora si vacia)
    dout      : out std_logic_vector(W-1 downto 0);     -- el dato leído, un ciclo después
    valido    : out std_logic;       -- dout es nuevo en este ciclo
    llena     : out std_logic;
    vacia     : out std_logic;
    ocupacion : out std_logic_vector(AW+1 downto 0)
  );
end fifo_sincrona;

architecture Behavioral of fifo_sincrona is

  type mem_t is array (natural range <>) of std_logic_vector(W-1 downto 0);
  signal mem     : mem_t(0 to (2**AW)-1);

  signal pe, pl : unsigned(AW+1 downto 0);         -- punteros de escritura y lectura

begin
  e_process: process(clk)
  begin
    if rising_edge(clk) then
      if esc and not llena then
        mem(to_integer(pe)) <= din;
      end if;
    end if;
  end process;

  l_process: process(clk)
  begin
    if rising_edge(clk) then
      if lee and not vacia then
        dout <= mem(to_integer(pl));
      end if;
    end if;
  end process;

  valid_process: process(clk, rst)
  begin
    if rst = '1' then
      pe     <= (others => '0');
      pl     <= (others => '0');
      valido <= '0';
    elsif rising_edge(clk) then
      if esc and not llena then
        pe <= pe + 1;
      end if;

      if lee and not vacia then
        pl <= pl + 1;
      end if;

      if (lee and not vacia) or (esc and not llena) then
        valido <= '1';
      else
        valido <= '0';
      end if;
    end if;
  end process;

  assign_occupacion: process(pe, pl)
  begin
    ocupacion <= std_logic_vector((pe - pl) mod (2**(AW+1)));
  end process;

  assign_vacia: process(pl)
  begin
    vacia <= '1' when to_integer(pl) = to_integer(unsigned'(x"FFFF" & pl(AW-1 downto 0))) else '0';
  end process;

  assign_llena: process(pe, pl)
  begin
    llena <= '1' when (to_integer(pe) = to_integer(unsigned'(x"FFFFFF" & pl(AW-1 downto 0)))) or (pe = x"FFFF" & pe(AW-1 downto 0)) else '0';
  end process;

end Behavioral;
