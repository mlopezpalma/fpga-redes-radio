-- 14a-avalon-mm: divisor entero sin signo como agente Avalon-MM (VHDL-2008).
-- Misma entidad, mapa y comportamiento ciclo a ciclo que divisor_avalon.v.
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity divisor_avalon is
  generic (W : positive := 32);             -- bits del dividendo y del divisor
  port (
    clk             : in  std_logic;
    rst             : in  std_logic;        -- síncrono, activo a nivel alto
    avs_address     : in  std_logic_vector(2 downto 0);
    avs_read        : in  std_logic;
    avs_write       : in  std_logic;
    avs_writedata   : in  std_logic_vector(31 downto 0);
    avs_byteenable  : in  std_logic_vector(3 downto 0);
    avs_waitrequest : out std_logic;
    avs_readdata    : out std_logic_vector(31 downto 0));
end entity;

architecture rtl of divisor_avalon is
  constant ID : unsigned(31 downto 0) := x"14A00100";
  signal dividendo, divisor, q, r : unsigned(W-1 downto 0) := (others => '0');
  signal cuenta   : unsigned(5 downto 0) := (others => '0');
  signal ocupado, por_cero, espera : std_logic := '0';
  signal rd_reg   : unsigned(31 downto 0) := (others => '0');
begin
  espera <= ocupado and (avs_read or avs_write)
            when avs_address(2 downto 1) = "01" or avs_address(2 downto 1) = "10"
            else '0';
  avs_waitrequest <= espera;
  avs_readdata    <= std_logic_vector(rd_reg);

  process (clk)
    variable m       : unsigned(31 downto 0);
    variable nuevo   : unsigned(W-1 downto 0);
    variable rr      : unsigned(W downto 0);      -- 2r + bit siguiente
    variable dif     : unsigned(W+1 downto 0);
    variable cabe    : std_logic;
    variable adr     : natural range 0 to 7;
  begin
    if rising_edge(clk) then
      adr := to_integer(unsigned(avs_address));
      for i in 0 to 3 loop
        m(8*i+7 downto 8*i) := (others => avs_byteenable(i));
      end loop;
      if rst = '1' then
        dividendo <= (others => '0'); divisor <= (others => '0');
        q <= (others => '0'); r <= (others => '0');
        cuenta <= (others => '0'); ocupado <= '0'; por_cero <= '0';
        rd_reg <= (others => '0');
      else
        -- lectura registrada (latencia fija de un ciclo)
        if avs_read = '1' and espera = '0' then
          case adr is
            when 0 => rd_reg <= ID;
            when 1 => rd_reg <= (1 => por_cero, 0 => ocupado, others => '0');
            when 2 => rd_reg <= resize(dividendo, 32);
            when 3 => rd_reg <= resize(divisor, 32);
            when 4 => rd_reg <= resize(q, 32);
            when 5 => rd_reg <= resize(r, 32);
            when others => rd_reg <= (others => '0');
          end case;
        end if;
        -- una iteración de la división con restauración
        if ocupado = '1' then
          rr   := r & q(W-1);
          dif  := ('0' & rr) - ("00" & divisor);
          cabe := not dif(W+1);
          if cabe = '1' then
            r <= dif(W-1 downto 0);
          else
            r <= rr(W-1 downto 0);
          end if;
          q       <= q(W-2 downto 0) & cabe;
          cuenta  <= cuenta - 1;
          ocupado <= '1' when cuenta /= 1 else '0';
        elsif avs_write = '1' and espera = '0' then
          if adr = 2 then
            dividendo <= (dividendo and not m(W-1 downto 0)) or
                         (unsigned(avs_writedata(W-1 downto 0))
                          and m(W-1 downto 0));
          end if;
          if adr = 3 then                   -- lanza: W iteraciones
            nuevo := (divisor and not m(W-1 downto 0))
                     or (unsigned(avs_writedata(W-1 downto 0)) and m(W-1 downto 0));
            divisor  <= nuevo;
            q        <= dividendo;
            r        <= (others => '0');
            cuenta   <= to_unsigned(W, 6);
            ocupado  <= '1';
            por_cero <= '1' when nuevo = 0 else '0';
          end if;
        end if;
      end if;
    end if;
  end process;
end architecture;
