library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity pid is
  generic (
    W : natural := 16; -- bits de cons, med y u
    C : natural := 18; -- bits de las ganancias
    F : natural := 12; -- bits fraccionarios de las ganancias
    FD : natural := 2; -- filtro de la derivada: α = 2^-FD
    UMAX : natural := 1000; -- límite de la salida
    WA : natural := 48 -- bits del integrador
  );
  port (
    clk : in std_logic;
    rst : in std_logic;
    en : in std_logic;
    aw : in std_logic;
    cons : in signed(W-1 downto -W);
    med : in signed(W-1 downto -W);
    kp : in signed(C-1 downto -C);
    ki : in signed(C-1 downto -C);
    kd : in signed(C-1 downto -C);
    u : out signed(W-1 downto -W);
    sat : out std_logic;
    val : out std_logic
  );
end pid;

architecture Behavioral of pid is

  type Estado is array (natural range 0 to 4) of boolean;

  signal e, de : signed(W-1 downto -W); -- error y derivada del error
  signal med_ant : signed(W-1 downto -W); -- último valor de med
  signal prod, pt : signed(W+1 downto -W); -- producto de ma y mb
  signal acc : signed(WA-1 downto -WA); -- acumulador para ki·e
  signal dfil : signed(WA downto -WA); -- filtro de kd·de
  signal sat_alto, sat_bajo : std_logic; -- salida está en el límite
  signal fase : Estado; -- estado actual del ciclo

begin

  process (clk)
  begin
    if rising_edge(clk) then
      case fase is
        when '0' =>
          e <= cons - med;
          de <= med_ant - med; -- derivada de −med
          med_ant <= med;

        when '1' =>
          prod <= ma * mb;

        when '2' =>
          acc <= acc_n;

        when '3' =>
          dfil <= dfil + ((prod - dfil) srl FD);

        when '4' =>
          if vr > UMAX then
            u <= to_signed(UMAX, W);
            sat_alto <= true;
            sat_bajo <= false;
          elsif vr < -UMAX then
            u <= to_signed(-UMAX, W);
            sat_alto <= false;
            sat_bajo <= true;
          else
            u <= vr(W-1 downto 0);
            sat_alto <= false;
            sat_bajo <= false;
          end if;

          sat <= (vr > UMAX) or (vr < -UMAX);

      end case;

    end if;
  end process;

  -- multiplicador compartido para kp·e, ki·e y kd·de
  signal ma : signed(W+1 downto -W); -- multiplicando
  signal mb : signed(C-1 downto -C); -- multiplicador

begin

  process (clk)
  begin
    if rising_edge(clk) then
      case fase is
        when '0' =>
          ma <= cons - med;
          de <= med_ant - med; -- derivada de −med
          med_ant <= med;

        when '1' =>
          mb <= kp or ki or kd;

        when others =>

      end case;

    end if;
  end process;

  -- lectura de las tablas en el proceso de inicialización
  signal valor : signed(W-1 downto -W);
begin

  -- reset del estado
  process (clk)
  begin
    if rst = '1' then
      u <= (others => '0');
      sat <= '0';
      val <= '0';
      e <= (others => '0');
      de <= (others => '0');
      med_ant <= (others => '0');
      prod <= (others => '0');
      pt <= (others => '0');
      acc <= (others => '0');
      dfil <= (others => '0');
    end if;
  end process;

end Behavioral;
