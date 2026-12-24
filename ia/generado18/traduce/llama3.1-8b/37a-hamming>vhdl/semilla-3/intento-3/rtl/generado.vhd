library IEEE;
use IEEE.STD_LOGIC;
use IEEE.NUMERIC_STD.ALL;

entity secded is
  Generic (
    K : natural := 64; -- bits de dato
    R : natural := (if K <= 1 then 2
                     elsif K <= 4 then 3
                     elsif K <= 11 then 4
                     elsif K <= 26 then 5
                     elsif K <= 57 then 6
                     elsif K <= 120 then 7
                     elsif K <= 247 then 8
                     else 9);
    N : natural := K + R + 1
  );
  Port (
    clk : in STD_LOGIC; -- reloj
    rst : in STD_LOGIC; -- reset síncrono
    cod_val : in STD_LOGIC; -- válido para la palabra codificada
    dato : in STD_LOGIC_VECTOR(K-1 downto 0); -- datos a codificar
    pal : out STD_LOGIC_VECTOR(N-1 downto 0); -- palabra codificada
    pal_val : out STD_LOGIC; -- válido para la palabra codificada
    dec_val : in STD_LOGIC; -- válido para la palabra recibida
    recibida : in STD_LOGIC_VECTOR(N-1 downto 0); -- palabra recibida
    corregido : out STD_LOGIC_VECTOR(K-1 downto 0); -- datos corregidos
    sindrome : out STD_LOGIC_VECTOR(R-1 downto 0); -- síndrome de errores
    err_simple : out STD_LOGIC; -- error simple en la posición s
    err_doble : out STD_LOGIC; -- dos errores (o más): dato no fiable
    dec_val_sal : out STD_LOGIC -- válido para la palabra recibida
  );
end secded;

architecture Behavioral of secded is

  type reg_t is record
    d_r : STD_LOGIC_VECTOR(K-1 downto 0);
    r_r : STD_LOGIC_VECTOR(N-1 downto 0);
    cv_r, dv_r : STD_LOGIC;
  end record;

  signal r : reg_t := (d_r => (others => '0'),
                       r_r => (others => '0'),
                       cv_r => '0',
                       dv_r => '0');

begin

  -- registros de entrada
  process(clk)
  begin
    if rising_edge(clk) then
      r.d_r <= dato;
      r.r_r <= recibida;
      r.cv_r <= cod_val and not rst;
      r.dv_r <= dec_val and not rst;
    end if;
  end process;

  -- calcula las posiciones de los datos en la palabra codificada
  function posicion(i: in natural) return natural is
    p, n : natural := -1;
  begin
    for p in 3 to N-1 loop
      if (p and (p-1)) /= 0 then
        n := n + 1;
        if n = i then
          return p;
        end if;
      end if;
    end loop;
    return 0;
  end function posicion;

  -- calcula la máscara para la posición j
  function mascara(j: in natural) return STD_LOGIC_VECTOR is
    p : natural := 1;
  begin
    for i in 1 to N-1 loop
      if (p and (i)) /= 0 then
        return std_logic_vector'(others => '0') or (std_logic_vector'(1 downto 0) shifted_right j);
      end if;
      p := p + 1;
    end loop;
    return std_logic_vector'(others => '0');
  end function mascara;

  -- calcula la palabra codificada
  x : STD_LOGIC_VECTOR(N-1 downto 0) := (others => '0');

  process
  begin
    for i in 0 to N-1 loop
      if i = 0 or (i and (i-1)) /= 0 then
        x(i) <= '0';
      else
        x(i) <= r.d_r(posicion(to_integer(unsigned'(' & std_logic_vector(i))));
      end if;
    end loop;
  end process;

  c : STD_LOGIC_VECTOR(N-1 downto 0) := (others => '0');

  process
  begin
    for i in 0 to N-1 loop
      if i /= 0 and (i and (i-1)) /= 0 then
        c(i) <= x(i) xor std_logic_vector(mascara(to_integer(unsigned'(' & std_logic_vector(i)))))(i);
      else
        c(i) <= x(i);
      end if;
    end loop;

    c(0) <= not (c(N-1 downto 1));
  end process;

  -- calcula el síndrome de errores
  s : STD_LOGIC_VECTOR(R-1 downto 0) := (others => '0');

  process
  begin
    for i in 0 to R-1 loop
      s(i) <= not (r.r_r and std_logic_vector(mascara(i)));
    end loop;
  end process;

  -- calcula los errores simples y dobles
  uno_en_s : STD_LOGIC_VECTOR(N-1 downto 0) := (others => '0');

  process
  begin
    if s = N then
      uno_en_s <= std_logic_vector(to_unsigned(1, N));
    end if;
  end process;

  arreglada : STD_LOGIC_VECTOR(N-1 downto 0) := (others => '0');

  process
  begin
    if r.dv_r and s = N then
      arreglada <= r.r_r xor uno_en_s;
    else
      arreglada <= (others => '0');
    end if;
  end process;

  extraido : STD_LOGIC_VECTOR(K-1 downto 0) := (others => '0');

  process
  begin
    for i in 0 to K-1 loop
      extraido(i) <= arreglada(posicion(to_integer(unsigned'(' & std_logic_vector(i))));
    end loop;
  end process;

  -- salida
  process(clk)
  begin
    if rising_edge(clk) then
      pal <= c;
      corregido <= extraido;
      sindrome <= s;
      err_simple <= r.dv_r and (s = N);
      err_doble <= r.dv_r and ((not (r.r_r and std_logic_vector(mascara(0))) or (s /= 0 and s < N)));
      if rst then
        pal_val <= '0';
        dec_val_sal <= '0';
      else
        pal_val <= r.cv_r;
        dec_val_sal <= r.dv_r;
      end if;
    end if;
  end process;

end Behavioral;
