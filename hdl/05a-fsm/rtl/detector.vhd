-- Detector de 1011 en VHDL-2008: la misma entidad que rtl/detector.v.
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity detector is
  generic (ONEHOT : natural := 1);   -- 1: un biestable por estado
  port (
    clk   : in  std_logic;
    rst   : in  std_logic;
    x     : in  std_logic;
    moore : out std_logic;
    mealy : out std_logic);
end entity;

architecture rtl of detector is
begin
  uno_caliente : if ONEHOT = 1 generate
    signal estado : std_logic_vector(4 downto 0);
  begin
    process (clk) begin
      if rising_edge(clk) then
        if rst = '1' then
          estado <= "00001";
        else
          estado(0) <= not x and (estado(0) or estado(2));
          estado(1) <= x and (estado(0) or estado(1) or estado(4));
          estado(2) <= not x and (estado(1) or estado(3) or estado(4));
          estado(3) <= x and estado(2);
          estado(4) <= x and estado(3);
        end if;
      end if;
    end process;
    moore <= estado(4);
    mealy <= estado(3) and x;
  end generate;

  binario : if ONEHOT /= 1 generate
    type estado_t is (S0, S1, S10, S101, S1011);
    signal estado : estado_t;
  begin
    process (clk) begin
      if rising_edge(clk) then
        if rst = '1' then
          estado <= S0;
        else
          case estado is
            when S0    => estado <= S1 when x = '1' else S0;
            when S1    => estado <= S1 when x = '1' else S10;
            when S10   => estado <= S101 when x = '1' else S0;
            when S101  => estado <= S1011 when x = '1' else S10;
            when S1011 => estado <= S1 when x = '1' else S10;
          end case;
        end if;
      end if;
    end process;
    moore <= '1' when estado = S1011 else '0';
    mealy <= x when estado = S101 else '0';
  end generate;
end architecture;
