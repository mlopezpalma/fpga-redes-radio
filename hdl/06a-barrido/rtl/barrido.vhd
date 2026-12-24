-- Barrido de LED con botón de pausa (capítulo 6): misma entidad y mismo
-- comportamiento ciclo a ciclo que barrido.v.
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity barrido is
    generic (
        N_LED : positive := 6;   -- LED de la placa (al menos 2)
        DIV   : positive := 4;   -- ciclos de reloj por paso del barrido
        M     : positive := 3    -- bits del antirrebote
    );
    port (
        clk   : in  std_logic;
        rst   : in  std_logic;   -- síncrono, activo a nivel alto
        boton : in  std_logic;   -- asíncrono, '1' = pulsado
        led   : out std_logic_vector(N_LED - 1 downto 0);
        pausa : out std_logic
    );
end entity;

architecture rtl of barrido is
    function bits(n : positive) return positive is   -- como $clog2
        variable b : natural := 0;
    begin
        while 2 ** b < n loop
            b := b + 1;
        end loop;
        return maximum(b, 1);
    end function;

    signal s1, s2, estable, previo : std_logic := '0';
    signal cr     : unsigned(M - 1 downto 0);
    signal cuenta : unsigned(bits(DIV) - 1 downto 0);
    signal paso, dir, pausa_r : std_logic;
    signal led_r  : std_logic_vector(N_LED - 1 downto 0);
begin
    led   <= led_r;
    pausa <= pausa_r;

    process (clk)
    begin
        if rising_edge(clk) then
            if rst = '1' then
                s1 <= '0'; s2 <= '0'; estable <= '0'; previo <= '0';
                cr <= (others => '0'); pausa_r <= '0';
                cuenta <= (others => '0'); paso <= '0';
                led_r <= (0 => '1', others => '0'); dir <= '0';
            else
                -- 1) sincronizador y antirrebote
                s1 <= boton;
                s2 <= s1;
                if s2 = estable then
                    cr <= (others => '0');
                elsif and cr then              -- reducción AND de VHDL-2008
                    estable <= s2;
                    cr <= (others => '0');
                else
                    cr <= cr + 1;
                end if;
                previo <= estable;
                if estable = '1' and previo = '0' then
                    pausa_r <= not pausa_r;
                end if;
                -- 2) divisor
                if cuenta = DIV - 1 then
                    cuenta <= (others => '0');
                    paso <= '1';
                else
                    cuenta <= cuenta + 1;
                    paso <= '0';
                end if;
                -- 3) barrido de ida y vuelta
                if paso = '1' and pausa_r = '0' then
                    if dir = '0' and led_r(N_LED - 1) = '1' then
                        dir <= '1';
                        led_r <= '0' & led_r(N_LED - 1 downto 1);
                    elsif dir = '1' and led_r(0) = '1' then
                        dir <= '0';
                        led_r <= led_r(N_LED - 2 downto 0) & '0';
                    elsif dir = '0' then
                        led_r <= led_r(N_LED - 2 downto 0) & '0';
                    else
                        led_r <= '0' & led_r(N_LED - 1 downto 1);
                    end if;
                end if;
            end if;
        end if;
    end process;
end architecture;
