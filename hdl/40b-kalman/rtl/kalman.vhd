-- Filtro de Kalman de dos estados (40b) en VHDL-2008: la misma entidad,
-- los mismos formatos y el mismo comportamiento ciclo a ciclo que kalman.v.
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity kalman is
  generic (
    Q00   : integer := 43;          -- pasos² por muestra
    Q11   : integer := 1024;        -- en unidades de P (2^-16 pasos²)
    R     : integer := 9000000;     -- pasos²: ruido del acelerómetro
    P0    : integer := 268435456;   -- pasos²: P00 inicial
    PB0   : integer := 4194304;     -- LSB²: P11 inicial
    GAMMA : integer := 16;          -- umbral de y²/S
    NREJ  : integer := 10           -- rechazos seguidos, como mucho
  );
  port (
    clk, rst, val_ent : in  std_logic;
    w       : in  signed(15 downto 0);
    z       : in  signed(31 downto 0);
    val_sal : out std_logic;
    theta   : out signed(31 downto 0);
    sesgo   : out signed(31 downto 0);
    anom    : out std_logic;
    k0      : out unsigned(23 downto 0)
  );
end entity;

architecture rtl of kalman is
  constant FS : natural := 16;
  constant FP : natural := 16;
  constant KB : natural := 24;
  constant SK : natural := 4;
  -- un entero de 32 bits por 2^16, en 48 bits
  function escala(v : integer) return signed is
  begin
    return shift_left(resize(to_signed(v, 32), 48), FP);
  end function;
  constant Q00S : signed(47 downto 0) := escala(Q00);
  constant RS   : signed(47 downto 0) := escala(R);
  constant KMAX : signed(24 downto 0) := to_signed(2**KB - 1, 25);
  constant M_KB : signed(72 downto 0) := shift_left(to_signed(1, 73), KB - 1);
  constant M_K1 : signed(72 downto 0) := shift_left(to_signed(1, 73), KB + SK - 1);

  signal th, b, p00, p01, p11 : signed(47 downto 0);
  signal thp, m00, m01, m11, y, s : signed(47 downto 0);
  signal sat  : std_logic;
  signal nrech : unsigned(3 downto 0);   -- rechazos seguidos
  signal anomalia : boolean;
  signal ma, k1 : signed(24 downto 0);
  signal mb   : signed(47 downto 0);
  signal mp   : signed(72 downto 0);
  signal resto  : unsigned(48 downto 0);
  signal quo  : unsigned(27 downto 0);
  signal cnt  : unsigned(5 downto 0);
  signal c    : unsigned(2 downto 0);
  signal est  : unsigned(3 downto 0);
  signal k0r  : unsigned(23 downto 0);
  constant REPOSO : unsigned(3 downto 0) := x"0";
  constant PRED   : unsigned(3 downto 0) := x"1";
  constant INNOV  : unsigned(3 downto 0) := x"2";
  constant NIS1   : unsigned(3 downto 0) := x"3";
  constant NIS2   : unsigned(3 downto 0) := x"4";
  constant DIV0   : unsigned(3 downto 0) := x"5";
  constant DIV1   : unsigned(3 downto 0) := x"6";
  constant PROD   : unsigned(3 downto 0) := x"7";
  constant FIN    : unsigned(3 downto 0) := x"8";

  signal yi    : signed(31 downto 0);
  signal r_kb, r_k1 : signed(72 downto 0);
  signal nis_y, nis_s : signed(79 downto 0);
  signal r2    : unsigned(48 downto 0);
  signal baja  : std_logic;
  signal a01   : unsigned(47 downto 0);
  signal qn    : unsigned(27 downto 0);
  signal k1q   : signed(24 downto 0);
begin
  yi    <= resize(shift_right(y, FS), 32);
  r_kb  <= shift_right(mp + M_KB, KB);
  r_k1  <= shift_right(mp + M_K1, KB + SK);
  nis_y <= shift_left(resize(mp, 80), FP);
  nis_s <= resize(to_signed(GAMMA, 32) * s, 80);
  r2    <= resto(47 downto 0) & '0';
  baja  <= '1' when r2 >= unsigned('0' & s) else '0';
  a01   <= unsigned(abs(m01));
  qn    <= quo(26 downto 0) & baja;
  k1q   <= signed('0' & qn(KB-1 downto 0));
  k0    <= k0r;
  anomalia <= sat = '1' or nis_y > nis_s;

  process (clk) begin                     -- el multiplicador
    if rising_edge(clk) then
      mp <= ma * mb;
    end if;
  end process;

  process (clk) begin
    if rising_edge(clk) then
      val_sal <= '0';
      if rst = '1' then
        est <= REPOSO;
        th <= (others => '0');  b <= (others => '0');
        k0r <= (others => '0');  k1 <= (others => '0');  nrech <= (others => '0');
        p00 <= escala(P0);  p01 <= (others => '0');  p11 <= escala(PB0);
      else
        case est is
          when REPOSO =>                  -- predicción
            if val_ent = '1' then
              thp <= th + shift_left(resize(w, 48), FS) - b;
              m00 <= p00 - shift_left(p01, 1) + p11 + Q00S;
              m01 <= p01 - p11;
              m11 <= p11 + Q11;
              y   <= shift_left(resize(z, 48), FS);
              est <= PRED;
            end if;
          when PRED =>                    -- innovación
            y <= y - thp;  s <= m00 + RS;  est <= INNOV;
          when INNOV =>                   -- y² para la anomalía
            sat <= '0' when yi(31 downto 24) = (31 downto 24 => yi(24)) else '1';
            ma <= yi(24 downto 0);  mb <= resize(yi(24 downto 0), 48);
            est <= NIS1;
          when NIS1 =>
            est <= NIS2;
          when NIS2 =>
            if anomalia and nrech < NREJ then    -- medida rechazada
              th <= thp;  p00 <= m00;  p01 <= m01;  p11 <= m11;
              anom <= '1';  nrech <= nrech + 1;  est <= FIN;
            else                                 -- K0 = P00⁻ / S
              anom <= '1' when anomalia else '0';
              nrech <= (others => '0');
              resto <= unsigned('0' & m00);  quo <= (others => '0');
              cnt <= to_unsigned(KB, 6);  est <= DIV0;
            end if;
          when DIV0 | DIV1 =>             -- un bit por ciclo
            resto <= r2 - unsigned('0' & s) when baja = '1' else r2;
            quo <= qn;
            cnt <= cnt - 1;
            if cnt = 1 and est = DIV0 then
              k0r <= qn(KB-1 downto 0);
              if a01 >= unsigned(s) then         -- |K1| ≥ 2^-SK: satura
                k1 <= -KMAX when m01(47) = '1' else KMAX;
                c <= (others => '0');  est <= PROD;
              else                               -- K1 = P01⁻ / S
                resto <= '0' & a01;  quo <= (others => '0');
                cnt <= to_unsigned(KB + SK, 6);  est <= DIV1;
              end if;
            elsif cnt = 1 then
              if qn(KB+SK-1 downto KB) /= 0 then
                k1 <= -KMAX when m01(47) = '1' else KMAX;
              else
                k1 <= -k1q when m01(47) = '1' else k1q;
              end if;
              c <= (others => '0');  est <= PROD;
            end if;
          when PROD =>                    -- cinco productos en cadena
            case to_integer(c) is
              when 0 => ma <= signed('0' & k0r);  mb <= y;
              when 1 => ma <= k1;                 mb <= y;
              when 2 => ma <= signed('0' & k0r);  mb <= m00;
              when 3 => ma <= signed('0' & k0r);  mb <= m01;
              when 4 => ma <= k1;                 mb <= m01;
              when others => null;
            end case;
            case to_integer(c) is
              when 2 => th  <= thp + r_kb(47 downto 0);
              when 3 => b   <= b   + r_k1(47 downto 0);
              when 4 => p00 <= m00 - r_kb(47 downto 0);
              when 5 => p01 <= m01 - r_kb(47 downto 0);
              when 6 => p11 <= m11 - r_k1(47 downto 0);
              when others => null;
            end case;
            c <= c + 1;
            if c = 6 then
              est <= FIN;
            end if;
          when FIN =>
            theta <= th(47 downto 16);  sesgo <= b(31 downto 0);
            val_sal <= '1';  est <= REPOSO;
          when others =>
            est <= REPOSO;
        end case;
      end if;
    end if;
  end process;
end architecture;
