-- Capa de línea de USB FS (12 Mb/s) en VHDL-2008: la misma entidad, los mismos
-- puertos y el mismo comportamiento ciclo a ciclo que rtl/usb_linea.v.
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity usb_linea is
    generic (S : natural := 2);
    port (
        clk, rst                : in  std_logic;
        tx_val                  : in  std_logic;
        tx_dato                 : in  std_logic_vector(7 downto 0);
        tx_ultimo, tx_crc16     : in  std_logic;
        tx_listo                : out std_logic;
        dp_o, dn_o, oe          : out std_logic;
        dp_i, dn_i              : in  std_logic;
        rx_val                  : out std_logic;
        rx_dato                 : out std_logic_vector(7 downto 0);
        rx_activo, rx_fin       : out std_logic;
        rx_crc16_ok, rx_crc5_ok : out std_logic;
        rx_err                  : out std_logic);
end entity;

architecture rtl of usb_linea is
    -- un paso del CRC reflejado con el bit b
    function paso(r : unsigned; b : std_logic; p : unsigned) return unsigned is
    begin
        if (r(0) xor b) = '1' then
            return shift_right(r, 1) xor p;
        end if;
        return shift_right(r, 1);
    end function;

    type est_tx_t is (REPOSO, SYNC, DATOS, TCRC, EOP1, EOP2, FINJ, SUELTA);
    type est_rx_t is (BUSCA, RDATOS, FINAL);
    signal div    : unsigned(1 downto 0) := "00";
    signal sp, sn : std_logic_vector(1 downto 0);
    signal ce     : std_logic;
    -- emisor
    signal et     : est_tx_t := REPOSO;
    signal sh     : unsigned(15 downto 0) := (others => '0');
    signal nbit   : unsigned(3 downto 0) := (others => '0');
    signal unos   : unsigned(2 downto 0) := (others => '0');
    signal ult, con_crc, es_pid : std_logic := '0';
    signal j      : std_logic := '1';
    signal se0    : std_logic := '0';
    signal crc    : unsigned(15 downto 0) := (others => '1');
    -- receptor
    signal e, e_ant, previo : std_logic_vector(1 downto 0) := "10";
    signal fase   : unsigned(1 downto 0) := "00";
    signal er     : est_rx_t := BUSCA;
    signal runos, ceros, rnbit : unsigned(2 downto 0) := (others => '0');
    signal primero, err : std_logic := '0';
    signal rsh    : std_logic_vector(7 downto 0) := (others => '0');
    signal c16    : unsigned(15 downto 0) := (others => '1');
    signal c5     : unsigned(4 downto 0) := (others => '1');
begin
    process (clk) begin
        if rising_edge(clk) then
            div <= "00" when rst = '1' else div + 1;
            sp <= sp(0) & dp_i;
            sn <= sn(0) & dn_i;
        end if;
    end process;
    ce <= '1' when div = 3 else '0';
    dp_o <= j and not se0;
    dn_o <= not j and not se0;

    emisor : process (clk)
        variable b : std_logic;
        variable cs : unsigned(15 downto 0);
    begin
        if rising_edge(clk) then
            b := sh(0);
            cs := paso(crc, b, x"A001");
            tx_listo <= '0';
            if rst = '1' then
                et <= REPOSO; oe <= '0'; j <= '1'; se0 <= '0';
                unos <= "000"; nbit <= "0000";
            elsif et = REPOSO then
                if tx_val = '1' and ce = '1' then      -- empieza el SYNC: 0x80
                    sh <= x"0080"; nbit <= "0000"; unos <= "000";
                    con_crc <= tx_crc16; et <= SYNC;
                end if;
            elsif ce = '1' then
                if unos = 6 and (et = SYNC or et = DATOS or et = TCRC
                                 or et = EOP1) then
                    j <= not j;                        -- el cero de relleno
                    unos <= "000";
                    oe <= '1';
                else
                    case et is
                        when SYNC | DATOS | TCRC =>
                            oe <= '1';
                            if b = '0' then j <= not j; end if;
                            unos <= unos + 1 when b = '1' else "000";
                            sh <= shift_right(sh, 1);
                            nbit <= nbit + 1;
                            if et = DATOS and es_pid = '0' then crc <= cs; end if;
                            if et /= TCRC and nbit = 7 then
                                nbit <= "0000";
                                if et = DATOS and ult = '1' then
                                    if con_crc = '1' then
                                        et <= TCRC;
                                        sh <= x"0000" when es_pid = '1' else not cs;
                                    else
                                        et <= EOP1;
                                    end if;
                                elsif tx_val = '1' then
                                    sh <= x"00" & unsigned(tx_dato);
                                    tx_listo <= '1';
                                    ult <= tx_ultimo;
                                    es_pid <= '1' when et = SYNC else '0';
                                    if et = SYNC then crc <= x"FFFF"; end if;
                                    et <= DATOS;
                                else
                                    et <= EOP1;
                                end if;
                            elsif et = TCRC and nbit = 15 then
                                et <= EOP1;
                            end if;
                        when EOP1 => se0 <= '1'; et <= EOP2;
                        when EOP2 => et <= FINJ;
                        when FINJ => se0 <= '0'; j <= '1'; et <= SUELTA;
                        when others => oe <= '0'; unos <= "000"; et <= REPOSO;
                    end case;
                end if;
            end if;
        end if;
    end process;

    e <= sp(1) & sn(1);                                -- 10 = J, 01 = K, 00 = SE0

    receptor : process (clk)
        variable bt : std_logic;
        variable muestra : boolean;
    begin
        if rising_edge(clk) then
            bt := '1' when e = previo else '0';         -- NRZI
            muestra := fase = S and e = e_ant;          -- no en el ciclo del cambio
            rx_val <= '0';
            rx_fin <= '0';
            e_ant <= e;
            fase <= "01" when e /= e_ant else fase + 1;
            if rst = '1' then
                er <= BUSCA; previo <= "10"; ceros <= "000"; rx_activo <= '0';
                fase <= "00"; e_ant <= "10";
            elsif muestra then
                case er is
                    when BUSCA =>
                        if e /= "00" then
                            previo <= e;
                            if bt = '0' then
                                if ceros /= 7 then ceros <= ceros + 1; end if;
                            elsif ceros >= 3 then              -- el 1 del SYNC
                                er <= RDATOS; rx_activo <= '1';
                                runos <= "001"; rnbit <= "000"; primero <= '1';
                                err <= '0'; c16 <= x"FFFF"; c5 <= "11111";
                                ceros <= "000";
                            else
                                ceros <= "000";
                            end if;
                        end if;
                    when RDATOS =>
                        if e = "00" then                        -- EOP
                            rx_fin <= '1'; rx_activo <= '0';
                            if rnbit /= 0 then rx_err <= '1';
                            else rx_err <= err; end if;
                            rx_crc16_ok <= '1' when c16 = x"B001" else '0';
                            rx_crc5_ok <= '1' when c5 = "00110" else '0';
                            er <= FINAL;
                        else
                            previo <= e;
                            if runos = 6 then                   -- relleno: se quita
                                runos <= "000";
                                if bt = '1' then err <= '1'; end if;
                            else
                                runos <= runos + 1 when bt = '1' else "000";
                                rsh <= bt & rsh(7 downto 1);
                                rnbit <= rnbit + 1;
                                if primero = '0' then
                                    c16 <= paso(c16, bt, x"A001");
                                    c5 <= paso(c5, bt, "10100");
                                end if;
                                if rnbit = 7 then
                                    rx_val <= '1';
                                    rx_dato <= bt & rsh(7 downto 1);
                                    primero <= '0';
                                end if;
                            end if;
                        end if;
                    when others =>
                        if e = "10" then              -- vuelta al reposo J
                            previo <= "10"; er <= BUSCA; ceros <= "000";
                        end if;
                end case;
            end if;
        end if;
    end process;
end architecture;
