-- RAM de doble puerto simple en VHDL-2008: la misma entidad y el mismo
-- comportamiento ciclo a ciclo que rtl/ram.v (latencia 2).
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity ram is
  generic (
    AW : positive := 10;   -- bits de dirección
    W  : positive := 16);  -- bits por palabra
  port (
    clk   : in  std_logic;
    rst   : in  std_logic;
    we    : in  std_logic;
    waddr : in  std_logic_vector(AW-1 downto 0);
    wdata : in  std_logic_vector(W-1 downto 0);
    re    : in  std_logic;
    raddr : in  std_logic_vector(AW-1 downto 0);
    rdata : out std_logic_vector(W-1 downto 0);
    rval  : out std_logic);
end entity;

architecture rtl of ram is
  type mem_t is array (0 to 2**AW - 1) of std_logic_vector(W-1 downto 0);
  signal mem : mem_t;
  signal q   : std_logic_vector(W-1 downto 0);
  signal v   : std_logic;
begin
  process (clk)
  begin
    if rising_edge(clk) then
      if we = '1' then
        mem(to_integer(unsigned(waddr))) <= wdata;
      end if;
      -- una señal se actualiza al final del ciclo: se lee el valor anterior
      if re = '1' then
        q <= mem(to_integer(unsigned(raddr)));
      end if;
      v <= '0' when rst = '1' else re;
      -- registro de salida de la BRAM
      if v = '1' then
        rdata <= q;
      end if;
      rval <= '0' when rst = '1' else v;
    end if;
  end process;
end architecture;
