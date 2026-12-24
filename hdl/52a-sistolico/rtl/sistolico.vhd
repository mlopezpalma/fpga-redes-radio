-- Array sistólico N×N, estacionario en salidas: la misma entidad que sistolico.v.
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity sistolico is
  generic (N : positive := 4; W : positive := 8; ACC : positive := 24);
  port (
    clk, rst                  : in  std_logic;
    ent_val, ent_pri, ent_ult : in  std_logic;
    a_col, b_fila             : in  std_logic_vector(N*W-1 downto 0);
    sal_val                   : out std_logic;
    c                         : out std_logic_vector(N*N*ACC-1 downto 0));
end entity;

architecture rtl of sistolico is
  type t_dat is array (natural range <>) of std_logic_vector(W-1 downto 0);
  type t_ban is array (natural range <>) of std_logic_vector(2 downto 0);
  signal a_s, b_s : t_dat(0 to N-1);         -- fila i y columna j tras el sesgo
  signal f_s      : t_ban(0 to N-1);         -- sus banderas (val, pri, ult)
  signal ah, bv   : t_dat(0 to N*N-1);       -- lo que cada PE pasa a sus vecinos
  signal fh       : t_ban(0 to N*N-1);
  signal hecho    : std_logic_vector(0 to N*N-1);
begin
  -- sesgo: la fila i y la columna i entran i ciclos tarde
  sesgo : for i in 0 to N-1 generate
    directo : if i = 0 generate
      a_s(0) <= a_col(W-1 downto 0);
      b_s(0) <= b_fila(W-1 downto 0);
      f_s(0) <= ent_val & ent_pri & ent_ult;
    end generate;
    retardo : if i > 0 generate
      signal da, db : t_dat(0 to i-1) := (others => (others => '0'));
      signal df     : t_ban(0 to i-1) := (others => (others => '0'));
    begin
      process (clk) begin
        if rising_edge(clk) then
          da <= a_col(W*i+W-1 downto W*i) & da(0 to i-2);
          db <= b_fila(W*i+W-1 downto W*i) & db(0 to i-2);
          if rst = '1' then
            df <= (others => (others => '0'));
          else
            df <= (ent_val & ent_pri & ent_ult) & df(0 to i-2);
          end if;
        end if;
      end process;
      a_s(i) <= da(i-1);
      b_s(i) <= db(i-1);
      f_s(i) <= df(i-1);
    end generate;
  end generate;
  -- la malla: el PE (i, j) recibe a de la izquierda y b de arriba
  fila : for i in 0 to N-1 generate
    col : for j in 0 to N-1 generate
      signal a_izq, b_arr  : std_logic_vector(W-1 downto 0);
      signal f_izq         : std_logic_vector(2 downto 0);
      signal a_r, b_r      : std_logic_vector(W-1 downto 0) := (others => '0');
      signal f_r, f_p      : std_logic_vector(2 downto 0) := "000";
      signal p             : signed(2*W-1 downto 0) := (others => '0');
      signal acum, res      : signed(ACC-1 downto 0) := (others => '0');
      signal h             : std_logic := '0';
    begin
      izq0 : if j = 0 generate
        a_izq <= a_s(i);
        f_izq <= f_s(i);
      end generate;
      izq : if j > 0 generate
        a_izq <= ah(N*i + j - 1);
        f_izq <= fh(N*i + j - 1);
      end generate;
      arr0 : if i = 0 generate
        b_arr <= b_s(j);
      end generate;
      arr : if i > 0 generate
        b_arr <= bv(N*(i-1) + j);
      end generate;
      process (clk)
        variable suma : signed(ACC-1 downto 0);
      begin
        if rising_edge(clk) then
          a_r <= a_izq;
          b_r <= b_arr;
          p   <= signed(a_r) * signed(b_r);
          if f_p(1) = '1' then
            suma := resize(p, ACC);
          else
            suma := acum + resize(p, ACC);
          end if;
          if f_p(2) = '1' then
            acum <= suma;                    -- k = 0 carga, el resto suma
          end if;
          if f_p(2) = '1' and f_p(0) = '1' then
            res <= suma;                    -- k = K − 1: copia el resultado
          end if;
          if rst = '1' then
            f_r <= "000"; f_p <= "000"; h <= '0';
          else
            f_r <= f_izq; f_p <= f_r; h <= f_p(2) and f_p(0);
          end if;
        end if;
      end process;
      ah(N*i + j) <= a_r;
      bv(N*i + j) <= b_r;
      fh(N*i + j) <= f_r;
      hecho(N*i + j) <= h;
      c(ACC*(N*i + j) + ACC - 1 downto ACC*(N*i + j)) <= std_logic_vector(res);
    end generate;
  end generate;
  sal_val <= hecho(N*N - 1);   -- el último PE en terminar marca la salida
end architecture;
