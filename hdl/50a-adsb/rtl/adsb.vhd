-- Receptor de Mode S / ADS-B en VHDL-2008: la misma entidad y el mismo ciclo
-- a ciclo que adsb.v. El CRC es el crc_paralelo de hdl/34c-crc.
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity adsb_rx is
    generic (
        W : positive := 12;             -- bits con signo de I y Q
        K : positive := 4               -- media de pulsos > K · media de silencio
                                        -- (potencia de 2)
    );
    port (
        clk      : in  std_logic;
        rst      : in  std_logic;
        i_in     : in  signed(W - 1 downto 0);
        q_in     : in  signed(W - 1 downto 0);
        val_in   : in  std_logic;
        umbral   : in  unsigned(W + 1 downto 0);
        msg      : out std_logic_vector(111 downto 0);
        largo    : out std_logic;
        sindrome : out std_logic_vector(23 downto 0);
        msg_val  : out std_logic
    );
end entity;

architecture rtl of adsb_rx is
    subtype mag_t is unsigned(W - 1 downto 0);
    type ventana_t is array (natural range <>) of mag_t;
    signal mag   : mag_t := (others => '0');
    signal mval  : std_logic := '0';
    signal v     : ventana_t(1 to 15) := (others => (others => '0'));
    signal e     : ventana_t(0 to 15);
    signal p, s  : unsigned(W + 7 downto 0);
    signal det   : std_logic;
    signal datos, mitad, lg, fin : std_logic := '0';
    signal a     : mag_t := (others => '0');
    signal nbit  : unsigned(6 downto 0) := (others => '0');
    signal sr    : std_logic_vector(111 downto 0) := (others => '0');
    signal bit_ppm, es_bit, lg_ya, crc_val, inicio : std_logic;
    signal total : unsigned(6 downto 0);
    signal crc   : std_logic_vector(23 downto 0);
    signal bit_v : std_logic_vector(0 downto 0);

    function absu(x : signed) return mag_t is
    begin
        if x(x'high) = '1' then
            return unsigned(-x);
        end if;
        return unsigned(x);
    end function;

    function ilog2(x : positive) return natural is
        variable n : natural := 0;
    begin
        while 2 ** n < x loop
            n := n + 1;
        end loop;
        return n;
    end function;

    function ext(x : mag_t) return unsigned is
    begin
        return resize(x, W + 8);
    end function;
begin
    -- etapa 1: magnitud max + min/2
    process (clk)
        variable ai, aq : mag_t;
    begin
        if rising_edge(clk) then
            if rst = '1' then
                mag <= (others => '0');
                mval <= '0';
            else
                ai := absu(i_in);
                aq := absu(q_in);
                if ai > aq then
                    mag <= ai + shift_right(aq, 1);
                else
                    mag <= aq + shift_right(ai, 1);
                end if;
                mval <= val_in;
            end if;
        end if;
    end process;

    -- ventana: e(0) la más antigua, e(15) = mag
    e(0 to 14) <= v(1 to 15);
    e(15) <= mag;
    process (clk)
    begin
        if rising_edge(clk) then
            if rst = '1' then
                v <= (others => (others => '0'));
            elsif mval = '1' then
                v <= e(1 to 15);
            end if;
        end if;
    end process;

    -- detector: suma, razón y forma
    p <= ext(e(0)) + ext(e(2)) + ext(e(7)) + ext(e(9));
    s <= ext(e(4)) + ext(e(5)) + ext(e(11)) + ext(e(12)) + ext(e(13)) + ext(e(14));
    det <= '1' when mval = '1' and p > umbral
                    and shift_left(p, 1) + p > shift_left(s, ilog2(2 * K))
                    and e(0) > e(1) and e(2) > e(1) and e(2) > e(3)
                    and e(7) > e(6) and e(7) > e(8) and e(9) > e(8) else '0';

    -- decisión PPM
    bit_ppm <= '1' when a > mag else '0';
    es_bit <= mval and not det and datos and mitad;
    lg_ya <= bit_ppm when nbit = 0 else lg;
    total <= to_unsigned(112, 7) when lg_ya = '1' else to_unsigned(56, 7);
    crc_val <= '1' when es_bit = '1' and nbit < total - 24 else '0';
    inicio <= '1' when nbit = 0 else '0';
    bit_v(0) <= bit_ppm;

    u_crc : entity work.crc_paralelo
        generic map (W => 24, D => 1, POLY => x"FFF409", INIT => x"000000",
                     XOROUT => x"000000", REFLEJADO => 0, RESIDUO => x"000000")
        port map (clk => clk, rst => rst, inicio => inicio, dato => bit_v,
                  dato_val => crc_val, crc => crc, residuo_ok => open);

    process (clk)
    begin
        if rising_edge(clk) then
            if rst = '1' then
                datos <= '0';
                mitad <= '0';
                fin <= '0';
                lg <= '0';
                nbit <= (others => '0');
                a <= (others => '0');
                sr <= (others => '0');
            else
                fin <= '0';
                if det = '1' then               -- preámbulo: empieza (o reempieza)
                    datos <= '1';
                    mitad <= '0';
                    nbit <= (others => '0');
                elsif mval = '1' and datos = '1' then
                    mitad <= not mitad;
                    if mitad = '0' then
                        a <= mag;
                    else
                        sr <= sr(110 downto 0) & bit_ppm;
                        lg <= lg_ya;
                        nbit <= nbit + 1;
                        if nbit + 1 = total then
                            datos <= '0';
                            fin <= '1';
                        end if;
                    end if;
                end if;
            end if;
        end if;
    end process;

    -- salida: un ciclo después del último bit
    process (clk)
    begin
        if rising_edge(clk) then
            if rst = '1' then
                msg_val <= '0';
            else
                msg_val <= fin;
                if fin = '1' then
                    msg <= sr when lg = '1'
                           else sr(55 downto 0) & (55 downto 0 => '0');
                    largo <= lg;
                    sindrome <= crc xor sr(23 downto 0);
                end if;
            end if;
        end if;
    end process;
end architecture;
