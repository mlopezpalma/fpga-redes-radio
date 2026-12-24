-- 19a-acelerador-wb en VHDL-2008: misma entidad, mismos puertos y mismo
-- comportamiento ciclo a ciclo que acelerador_wb.v (ver su mapa de registros).
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity acelerador_wb is
    port (
        clk      : in  std_logic;
        rst      : in  std_logic;           -- síncrono, activo a nivel alto
        wb_cyc_i : in  std_logic;
        wb_stb_i : in  std_logic;
        wb_we_i  : in  std_logic;
        wb_adr_i : in  std_logic_vector(2 downto 0);
        wb_sel_i : in  std_logic_vector(3 downto 0);
        wb_dat_i : in  std_logic_vector(31 downto 0);
        wb_dat_o : out std_logic_vector(31 downto 0);
        wb_ack_o : out std_logic
    );
end entity;

architecture rtl of acelerador_wb is
    constant ID : std_logic_vector(31 downto 0) := x"19A00100";
    type productos_t is array (0 to 3) of signed(15 downto 0);
    signal a, b      : std_logic_vector(31 downto 0) := (others => '0');
    signal acc, n    : unsigned(31 downto 0) := (others => '0');
    signal despl     : unsigned(4 downto 0) := (others => '0');
    signal p         : productos_t;
    signal p_val     : std_logic := '0';
    signal ack       : std_logic := '0';

    -- bytes de nuevo donde sel vale uno; los de viejo en el resto
    function mezcla(viejo, nuevo : std_logic_vector(31 downto 0);
                    sel : std_logic_vector(3 downto 0))
        return std_logic_vector is
        variable r : std_logic_vector(31 downto 0) := viejo;
    begin
        for k in 0 to 3 loop
            if sel(k) = '1' then
                r(8*k+7 downto 8*k) := nuevo(8*k+7 downto 8*k);
            end if;
        end loop;
        return r;
    end function;
begin
    wb_ack_o <= ack;

    process (clk)
        variable acceso, escribe : boolean;
        variable b_nuevo         : std_logic_vector(31 downto 0);
        variable suma            : signed(17 downto 0);
        variable escalado        : signed(31 downto 0);
        variable res             : unsigned(31 downto 0);
        variable adr             : natural range 0 to 7;
    begin
        if rising_edge(clk) then
            acceso  := wb_cyc_i = '1' and wb_stb_i = '1' and ack = '0';
            escribe := acceso and wb_we_i = '1';
            adr     := to_integer(unsigned(wb_adr_i));
            b_nuevo := mezcla(b, wb_dat_i, wb_sel_i);
            suma := resize(p(0), 18) + p(1) + p(2) + p(3);
            escalado := shift_right(signed(acc), to_integer(despl));
            if escalado < 0 then
                res := (others => '0');
            elsif escalado > 127 then
                res := to_unsigned(127, 32);
            else
                res := unsigned(escalado);
            end if;
            if rst = '1' then
                ack <= '0';
                a <= (others => '0'); b <= (others => '0');
                acc <= (others => '0'); n <= (others => '0');
                despl <= (others => '0');
                p_val <= '0';
            else
                ack <= '1' when acceso else '0';
                p_val <= '1' when escribe and adr = 3 else '0';
                if escribe then
                    case adr is
                        when 2 => a <= mezcla(a, wb_dat_i, wb_sel_i);
                        when 3 => b <= b_nuevo;
                        when 6 =>
                            if wb_sel_i(0) = '1' then
                                despl <= unsigned(wb_dat_i(4 downto 0));
                            end if;
                        when others => null;
                    end case;
                end if;
                -- borrar tiene prioridad sobre la acumulación pendiente
                if escribe and adr = 1 and wb_sel_i(0) = '1'
                        and wb_dat_i(0) = '1' then
                    acc <= (others => '0');
                    n   <= (others => '0');
                elsif p_val = '1' then
                    acc <= acc + unsigned(resize(suma, 32));
                    n   <= n + 1;
                end if;
            end if;
            -- etapa 1: productos de 8 × 8 con signo
            for k in 0 to 3 loop
                p(k) <= signed(a(8*k+7 downto 8*k))
                        * signed(b_nuevo(8*k+7 downto 8*k));
            end loop;
            -- lectura registrada: el dato sale con el ack
            if acceso and wb_we_i = '0' then
                case adr is
                    when 0 => wb_dat_o <= ID;
                    when 2 => wb_dat_o <= a;
                    when 3 => wb_dat_o <= b;
                    when 4 => wb_dat_o <= std_logic_vector(acc);
                    when 5 => wb_dat_o <= std_logic_vector(n);
                    when 6 => wb_dat_o <= std_logic_vector(resize(despl, 32));
                    when 7 => wb_dat_o <= std_logic_vector(res);
                    when others => wb_dat_o <= (others => '0');
                end case;
            end if;
        end if;
    end process;
end architecture;
