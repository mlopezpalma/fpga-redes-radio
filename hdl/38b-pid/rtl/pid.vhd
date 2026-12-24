-- PID discreto en coma fija, en VHDL-2008: la misma entidad que pid.v.
-- Un multiplicador compartido; antiwindup por integración condicional.
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity pid is
  generic (W : positive := 16; C : positive := 18; F : positive := 12;
           FD : natural := 2; UMAX : positive := 1000; WA : positive := 48);
  port (
    clk, rst, en, aw : in  std_logic;
    cons, med         : in  signed(W-1 downto 0);
    kp, ki, kd       : in  signed(C-1 downto 0);
    u                : out signed(W-1 downto 0);
    sat, val         : out std_logic);
end entity;

architecture rtl of pid is
  constant WP : positive := W + 1 + C;
  constant L  : signed(WA-1 downto 0) := shift_left(to_signed(UMAX, WA), F);
  signal e, de     : signed(W downto 0) := (others => '0');
  signal med_ant   : signed(W-1 downto 0) := (others => '0');
  signal prod, pt  : signed(WP-1 downto 0) := (others => '0');
  signal acc       : signed(WA-1 downto 0) := (others => '0');
  signal dfil      : signed(WP downto 0) := (others => '0');
  signal sat_alto, sat_bajo : std_logic := '0';
  signal fase      : std_logic_vector(4 downto 0) := (others => '0');
begin
  process (clk)
    variable ma            : signed(W downto 0);
    variable mb            : signed(C-1 downto 0);
    variable para          : boolean;
    variable suma, acc_n   : signed(WA-1 downto 0);
    variable v, vr         : signed(WA+1 downto 0);
  begin
    if rising_edge(clk) then
      -- operandos del multiplicador y propuesta del integrador
      ma := de when fase(2) = '1' else e;
      mb := kp when fase(0) = '1' else ki when fase(1) = '1' else kd;
      para := aw = '1' and ((sat_alto = '1' and e > 0)
                            or (sat_bajo = '1' and e < 0));
      suma := acc + resize(prod, WA);
      if para then
        acc_n := acc;
      elsif aw = '1' and suma > L then
        acc_n := L;
      elsif aw = '1' and suma < -L then
        acc_n := -L;
      else
        acc_n := suma;
      end if;
      v  := resize(pt, WA + 2) + resize(acc, WA + 2) + resize(dfil, WA + 2);
      vr := shift_right(v + shift_left(to_signed(1, WA + 2), F - 1), F);
      if rst = '1' then
        e <= (others => '0');  de <= (others => '0');
        med_ant <= (others => '0');  prod <= (others => '0');
        pt <= (others => '0');  acc <= (others => '0');
        dfil <= (others => '0');  u <= (others => '0');  fase <= (others => '0');
        sat <= '0';  sat_alto <= '0';  sat_bajo <= '0';  val <= '0';
      else
        fase <= fase(3 downto 0) & (en and (fase ?= "00000"));
        val  <= fase(4);
        if en = '1' and fase = "00000" then          -- ciclo 0
          e       <= resize(cons, W + 1) - resize(med, W + 1);
          de      <= resize(med_ant, W + 1) - resize(med, W + 1);
          med_ant <= med;
        end if;
        if fase(2 downto 0) /= "000" then             -- ciclos 1 a 3
          prod <= ma * mb;
        end if;
        if fase(1) = '1' then pt <= prod; end if;
        if fase(2) = '1' then acc <= acc_n; end if;
        if fase(3) = '1' then
          dfil <= dfil + shift_right(resize(prod, WP + 1) - dfil, FD);
        end if;
        if fase(4) = '1' then                         -- ciclo 5
          if vr > UMAX then
            u <= to_signed(UMAX, W);   sat <= '1';
            sat_alto <= '1';  sat_bajo <= '0';
          elsif vr < -UMAX then
            u <= to_signed(-UMAX, W);  sat <= '1';
            sat_alto <= '0';  sat_bajo <= '1';
          else
            u <= vr(W-1 downto 0);     sat <= '0';
            sat_alto <= '0';  sat_bajo <= '0';
          end if;
        end if;
      end if;
    end if;
  end process;
end architecture;
