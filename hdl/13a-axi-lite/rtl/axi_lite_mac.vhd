-- 13a-axi-lite en VHDL-2008: la misma entidad y el mismo comportamiento
-- ciclo a ciclo que axi_lite_mac.v (mapa de registros en el Verilog).
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity axi_lite_mac is
  generic (AW : natural := 5);
  port (
    clk, rst      : in  std_logic;
    s_axi_awaddr  : in  std_logic_vector(AW-1 downto 0);
    s_axi_awvalid : in  std_logic;
    s_axi_awready : out std_logic;
    s_axi_wdata   : in  std_logic_vector(31 downto 0);
    s_axi_wstrb   : in  std_logic_vector(3 downto 0);
    s_axi_wvalid  : in  std_logic;
    s_axi_wready  : out std_logic;
    s_axi_bresp   : out std_logic_vector(1 downto 0);
    s_axi_bvalid  : out std_logic;
    s_axi_bready  : in  std_logic;
    s_axi_araddr  : in  std_logic_vector(AW-1 downto 0);
    s_axi_arvalid : in  std_logic;
    s_axi_arready : out std_logic;
    s_axi_rdata   : out std_logic_vector(31 downto 0);
    s_axi_rresp   : out std_logic_vector(1 downto 0);
    s_axi_rvalid  : out std_logic;
    s_axi_rready  : in  std_logic);
end entity;

architecture rtl of axi_lite_mac is
  constant OKAY   : std_logic_vector(1 downto 0) := "00";
  constant SLVERR : std_logic_vector(1 downto 0) := "10";
  constant ID     : std_logic_vector(31 downto 0) := x"13A00100";
  signal aw_ok, w_ok, bvalid, rvalid : std_logic := '0';
  signal aw_reg  : unsigned(AW-3 downto 0);
  signal w_dato  : std_logic_vector(31 downto 0);
  signal w_strb  : std_logic_vector(3 downto 0);
  signal a, b, acc, n : unsigned(31 downto 0);
  signal prod, m : std_logic_vector(31 downto 0);
  signal awready, wready, arready : std_logic;
begin
  awready <= not aw_ok and not bvalid;
  wready  <= not w_ok and not bvalid;
  arready <= not rvalid;
  s_axi_awready <= awready;
  s_axi_wready  <= wready;
  s_axi_arready <= arready;
  s_axi_bvalid  <= bvalid;
  s_axi_rvalid  <= rvalid;
  prod <= std_logic_vector(signed(a(15 downto 0)) * signed(b(15 downto 0)));
  -- máscara de bytes: cada bit de wstrb habilita 8 bits
  gen_m : for i in 0 to 3 generate
    m(8*i+7 downto 8*i) <= (others => w_strb(i));
  end generate;

  escritura : process (clk)
    variable mu : unsigned(31 downto 0);
  begin
    if rising_edge(clk) then
      mu := unsigned(m);
      if rst = '1' then
        aw_ok <= '0'; w_ok <= '0'; bvalid <= '0'; s_axi_bresp <= OKAY;
        a <= (others => '0'); b <= (others => '0');
        acc <= (others => '0'); n <= (others => '0');
      else
        if s_axi_awvalid = '1' and awready = '1' then
          aw_ok  <= '1';
          aw_reg <= unsigned(s_axi_awaddr(AW-1 downto 2));
        end if;
        if s_axi_wvalid = '1' and wready = '1' then
          w_ok <= '1'; w_dato <= s_axi_wdata; w_strb <= s_axi_wstrb;
        end if;
        if aw_ok = '1' and w_ok = '1' and bvalid = '0' then
          aw_ok <= '0'; w_ok <= '0'; bvalid <= '1'; s_axi_bresp <= OKAY;
          case to_integer(aw_reg) is
            when 1 =>
              if w_strb(0) = '1' then
                if w_dato(1) = '1' then
                  acc <= (others => '0'); n <= (others => '0');
                elsif w_dato(0) = '1' then
                  acc <= acc + unsigned(prod); n <= n + 1;
                end if;
              end if;
            when 2 => a <= (a and not mu) or (unsigned(w_dato) and mu);
            when 3 => b <= (b and not mu) or (unsigned(w_dato) and mu);
            when 7 => s_axi_bresp <= SLVERR;
            when others => null;            -- solo lectura: se ignora
          end case;
        elsif bvalid = '1' and s_axi_bready = '1' then
          bvalid <= '0';
        end if;
      end if;
    end if;
  end process;

  lectura : process (clk)
  begin
    if rising_edge(clk) then
      if rst = '1' then
        rvalid <= '0'; s_axi_rdata <= (others => '0'); s_axi_rresp <= OKAY;
      elsif s_axi_arvalid = '1' and arready = '1' then
        rvalid <= '1'; s_axi_rresp <= OKAY;
        case to_integer(unsigned(s_axi_araddr(AW-1 downto 2))) is
          when 0 => s_axi_rdata <= ID;
          when 1 => s_axi_rdata <= (others => '0');
          when 2 => s_axi_rdata <= std_logic_vector(a);
          when 3 => s_axi_rdata <= std_logic_vector(b);
          when 4 => s_axi_rdata <= prod;
          when 5 => s_axi_rdata <= std_logic_vector(acc);
          when 6 => s_axi_rdata <= std_logic_vector(n);
          when others =>
            s_axi_rdata <= (others => '0'); s_axi_rresp <= SLVERR;
        end case;
      elsif s_axi_rready = '1' then
        rvalid <= '0';
      end if;
    end if;
  end process;
end architecture;
