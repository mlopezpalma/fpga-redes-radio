-- FIFO síncrona en VHDL-2008: la misma entidad que rtl/fifo_sincrona.v.
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity fifo_sincrona is
  generic (
    W  : positive := 8;    -- bits por palabra
    AW : positive := 4);   -- bits de dirección
  port (
    clk       : in  std_logic;
    rst       : in  std_logic;
    esc       : in  std_logic;
    din       : in  std_logic_vector(W-1 downto 0);
    lee       : in  std_logic;
    dout      : out std_logic_vector(W-1 downto 0);
    valido    : out std_logic;
    llena     : out std_logic;
    vacia     : out std_logic;
    ocupacion : out std_logic_vector(AW downto 0));
end entity;

architecture rtl of fifo_sincrona is
  type mem_t is array (0 to 2**AW - 1) of std_logic_vector(W-1 downto 0);
  signal mem    : mem_t;
  signal pe, pl : unsigned(AW downto 0) := (others => '0');
  signal e, l, ll, va : std_logic;
begin
  va <= '1' when pe = pl else '0';
  ll <= '1' when pe = (not pl(AW)) & pl(AW-1 downto 0) else '0';
  e  <= esc and not ll;
  l  <= lee and not va;
  vacia <= va;
  llena <= ll;
  ocupacion <= std_logic_vector(pe - pl);

  process (clk) begin
    if rising_edge(clk) then
      if e = '1' then
        mem(to_integer(pe(AW-1 downto 0))) <= din;
      end if;
      if l = '1' then
        dout <= mem(to_integer(pl(AW-1 downto 0)));
      end if;
      if rst = '1' then
        pe <= (others => '0');
        pl <= (others => '0');
        valido <= '0';
      else
        pe <= pe + ("" & e);
        pl <= pl + ("" & l);
        valido <= l;
      end if;
    end if;
  end process;
end architecture;
