-- CIC diezmador (29a), VHDL-2008: misma entidad y comportamiento que cic_dec.v.
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity cic_dec is
  generic (
    R    : positive := 16;    -- factor de diezmado
    N    : positive := 4;     -- etapas
    M    : positive := 1;     -- retardo diferencial
    WIN  : positive := 16;    -- bits de la entrada
    WOUT : positive := 16);   -- bits de la salida
  port (
    clk   : in  std_logic;
    rst   : in  std_logic;
    x     : in  signed(WIN-1 downto 0);
    x_val : in  std_logic;
    y     : out signed(WOUT-1 downto 0);
    y_val : out std_logic);
end entity;

architecture rtl of cic_dec is
  function clog2(v : positive) return natural is
    variable b : natural := 0;
  begin
    while 2**b < v loop
      b := b + 1;
    end loop;
    return b;
  end function;

  constant B : positive := WIN + N * clog2(R * M);   -- crecimiento de bits
  type regs_t is array (natural range <>) of signed(B-1 downto 0);
  signal ig : regs_t(0 to N-1)   := (others => (others => '0'));  -- integradores
  signal cp : regs_t(0 to N-1)   := (others => (others => '0'));  -- peines
  signal dl : regs_t(0 to N*M-1) := (others => (others => '0'));  -- retardos
  signal s  : std_logic_vector(0 to N) := (others => '0');
  signal cnt : natural range 0 to R-1 := 0;
begin
  process (clk)
    variable u : signed(B-1 downto 0);
  begin
    if rising_edge(clk) then
      if rst = '1' then
        ig  <= (others => (others => '0'));
        dl  <= (others => (others => '0'));
        s   <= (others => '0');
        cnt <= 0;
      else
        -- integradores a la tasa de entrada (segmentados)
        if x_val = '1' then
          ig(0) <= ig(0) + resize(x, B);
          for j in 1 to N-1 loop
            ig(j) <= ig(j) + ig(j-1);
          end loop;
          cnt <= 0 when cnt = R-1 else cnt + 1;
        end if;
        -- diezmado y peines a la tasa de salida
        s(0) <= x_val when cnt = R-1 else '0';
        for k in 0 to N-1 loop
          s(k+1) <= s(k);
          if s(k) = '1' then
            if k = 0 then
              u := ig(N-1);
            else
              u := cp(k-1);
            end if;
            cp(k) <= u - dl(k*M + M-1);
            dl(k*M) <= u;
            for i in 1 to M-1 loop
              dl(k*M + i) <= dl(k*M + i - 1);
            end loop;
          end if;
        end loop;
      end if;
      -- salida: los WOUT bits altos del último peine
      y_val <= '0' when rst = '1' else s(N);
      if s(N) = '1' then
        y <= cp(N-1)(B-1 downto B-WOUT);
      end if;
    end if;
  end process;
end architecture;
