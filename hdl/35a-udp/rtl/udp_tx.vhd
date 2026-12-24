-- 35a-udp en VHDL-2008: la misma entidad y el mismo comportamiento ciclo a
-- ciclo que udp_tx.v (Ethernet II + IPv4 + UDP por GMII, FCS y suma de IPv4).
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity udp_tx is
    generic (
        LONG       : natural := 64;
        AW         : natural := 6;
        REG_RAM    : natural := 1;
        MAC_DST    : std_logic_vector(47 downto 0) := x"FFFFFFFFFFFF";
        MAC_SRC    : std_logic_vector(47 downto 0) := x"020000000030";
        IP_SRC     : std_logic_vector(31 downto 0) := x"C0A80A1E";
        IP_DST     : std_logic_vector(31 downto 0) := x"C0A80A01";
        PUERTO_SRC : natural := 30000;
        PUERTO_DST : natural := 30001;
        TTL        : natural := 64);
    port (
        clk, rst : in  std_logic;
        escribe  : in  std_logic;
        dir      : in  std_logic_vector(AW - 1 downto 0);
        dato     : in  std_logic_vector(7 downto 0);
        envia    : in  std_logic;
        ocupado  : out std_logic;
        txd      : out std_logic_vector(7 downto 0);
        tx_en    : out std_logic);
end entity;

architecture rtl of udp_tx is
    constant CAB : natural := 8 + 42;
    constant FIN : natural := CAB + LONG + 4;
    constant TOT : natural := FIN + 11;
    subtype byte is std_logic_vector(7 downto 0);

    function u16(v : natural) return unsigned is
    begin
        return to_unsigned(v, 16);
    end function;

    function pliega(s : unsigned(31 downto 0)) return unsigned is
        variable t : unsigned(16 downto 0);
    begin
        t := ('0' & s(15 downto 0)) + ('0' & s(31 downto 16));
        return t(15 downto 0) + t(16 downto 16);
    end function;

    function suma_fija return unsigned is
        variable s : unsigned(31 downto 0);
    begin
        s := to_unsigned(16#4500# + 20 + 8 + LONG + 16#4000# + TTL * 256 + 17, 32)
             + unsigned(IP_SRC(31 downto 16)) + unsigned(IP_SRC(15 downto 0))
             + unsigned(IP_DST(31 downto 16)) + unsigned(IP_DST(15 downto 0));
        return pliega(s);
    end function;
    constant C_IP : unsigned(15 downto 0) := suma_fija;

    -- los 42 bytes de cabecera en un vector; k elige uno (multiplexor)
    function octeto(k : natural; id, sm : unsigned(15 downto 0)) return byte is
        constant LON_IP  : std_logic_vector(15 downto 0) :=
            std_logic_vector(u16(20 + 8 + LONG));
        constant LON_UDP : std_logic_vector(15 downto 0) :=
            std_logic_vector(u16(8 + LONG));
        variable v : std_logic_vector(335 downto 0);
        variable r : byte := x"00";            -- suma UDP = 0
    begin
        v := MAC_DST & MAC_SRC & x"0800"                       -- Ethernet II
             & x"4500" & LON_IP & std_logic_vector(id) & x"4000"
             & std_logic_vector(to_unsigned(TTL, 8)) & x"11"
             & std_logic_vector(sm) & IP_SRC & IP_DST          -- IPv4
             & std_logic_vector(u16(PUERTO_SRC))
             & std_logic_vector(u16(PUERTO_DST)) & LON_UDP & x"0000";  -- UDP
        for i in 0 to 41 loop
            if k = i then
                r := v(335 - 8 * i downto 328 - 8 * i);
            end if;
        end loop;
        return r;
    end function;

    type ram_t is array (0 to 2**AW - 1) of byte;
    signal mem : ram_t;
    signal leido, leido2, b_cab, b : byte;
    signal activo : std_logic := '0';
    signal pos : unsigned(10 downto 0) := (others => '0');
    signal ident, suma : unsigned(15 downto 0) := (others => '0');
    signal tipo : unsigned(2 downto 0) := "101";
    signal k_fcs : unsigned(1 downto 0);
    signal nc : std_logic_vector(31 downto 0);   -- CRC ya complementado
    signal inicio, dato_val : std_logic;
    constant PRE : unsigned(2 downto 0) := "000";
    constant SFD : unsigned(2 downto 0) := "001";
    constant CABE : unsigned(2 downto 0) := "010";
    constant CARGA : unsigned(2 downto 0) := "011";
    constant FCS : unsigned(2 downto 0) := "100";
    constant NADA : unsigned(2 downto 0) := "101";
begin
    ocupado <= activo;
    -- CRC-32 de 8 bits por ciclo de hdl/34c-crc
    inicio <= '1' when tipo = SFD else '0';
    dato_val <= '1' when tipo = CABE or tipo = CARGA else '0';
    crc32 : entity work.crc_paralelo
        port map (clk => clk, rst => rst, inicio => inicio, dato => b,
                  dato_val => dato_val, crc => nc, residuo_ok => open);
    b <= b_cab when tipo /= CARGA else leido2 when REG_RAM = 1 else leido;

    process (clk)
        variable s17 : unsigned(16 downto 0);
        variable p : natural;
    begin
        if rising_edge(clk) then
            -- RAM de la carga, leída un byte por delante (dos registros)
            if escribe = '1' then
                mem(to_integer(unsigned(dir))) <= dato;
            end if;
            leido <= mem(to_integer(resize(pos - CAB + REG_RAM, AW)));
            leido2 <= leido;
            -- etapa A
            if rst = '1' then
                activo <= '0';
                pos <= (others => '0');
                ident <= (others => '0');
            elsif activo = '0' then
                if envia = '1' then
                    activo <= '1';
                    pos <= (others => '0');
                    s17 := ('0' & C_IP) + ('0' & ident);
                    suma <= not (s17(15 downto 0) + s17(16 downto 16));
                end if;
            elsif pos = TOT - 1 then
                activo <= '0';
                ident <= ident + 1;
            else
                pos <= pos + 1;
            end if;
            -- etapa B
            p := to_integer(pos);
            b_cab <= octeto(to_integer(resize(pos - 8, 6)), ident, suma);
            k_fcs <= resize(pos - (CAB + LONG), 2);
            if rst = '1' or activo = '0' then tipo <= NADA;
            elsif p < 7 then                   tipo <= PRE;
            elsif p = 7 then                   tipo <= SFD;
            elsif p < CAB then                 tipo <= CABE;
            elsif p < CAB + LONG then          tipo <= CARGA;
            elsif p < FIN then                 tipo <= FCS;
            else                               tipo <= NADA;
            end if;
            -- etapa C
            tx_en <= '0' when tipo = NADA else '1';
            case tipo is
                when PRE  => txd <= x"55";
                when SFD  => txd <= x"D5";
                when FCS  => txd <= nc(8 * to_integer(k_fcs) + 7
                                       downto 8 * to_integer(k_fcs));
                when NADA => txd <= x"00";
                when others => txd <= b;
            end case;
        end if;
    end process;
end architecture;
