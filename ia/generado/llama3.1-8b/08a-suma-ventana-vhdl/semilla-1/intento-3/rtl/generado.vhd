library IEEE;
use IEEE.NUMERIC_STD.ALL;
use IEEE.STD_LOGIC.ALL;

package suma_ventana_pkg is
    function clog2(N : natural) return natural;
end package suma_ventana_pkg;

package body suma_ventana_pkg is
    function clog2(N : natural) return natural is
        variable resultado : natural := 0;
    begin
        while (2 ** resultado < N) loop
            resultado := resultado + 1;
        end loop;
        return resultado;
    end function clog2;
end package body suma_ventana_pkg;

library IEEE;
use IEEE.NUMERIC_STD.ALL;
use IEEE.STD_LOGIC.ALL;
use work.suma_ventana_pkg.all;

entity suma_ventana is
    Generic (
        W : natural := 12; -- anchura de los registros de x y y
        N : natural := 8;  -- ancho de la ventana
        ARQ : natural range 0 to 2 := 2  -- tipo de arquitectura (0: cadena, 1: árbol, 2: árbol segmentado)
    );
    Port (
        clk     : in STD_LOGIC;   -- reloj
        rst     : in STD_LOGIC;   -- reset síncrono activo alto
        ent_val : in STD_LOGIC;   -- entrada válida (1 si hay una muestra en el registro x)
        x       : in SIGNED(W-1 downto 0);  -- entrada de la suma
        sal_val : out STD_LOGIC;  -- salida válida (1 cuando se ha calculado la suma)
        y       : out SIGNED(W+clog2(N)-1 downto 0)   -- salida de la suma
    );
end entity suma_ventana;

architecture Behavioral of suma_ventana is
    type registro_t is array(ARQ-1 downto 0) of SIGNED(W-1 downto 0);
    signal registros : registro_t := (others => (others => (others => '0')));

begin

    -- reset: borra los registros y las señales de validez
    procesar_reset:
        process(clk)
        begin
            if rising_edge(clk) then
                if rst = '1' then
                    registros <= (others => (others => (others => '0')));
                    ent_val <= '0';
                    sal_val <= '0';
                end if;
            end if;
        end process procesar_reset;

    -- calcular la suma de ventana: depende del tipo de arquitectura
    procesar_suma:
        process(clk)
        begin
            if rising_edge(clk) then
                if ent_val = '1' then  -- hay una muestra en el registro x
                    registros(ARQ-1 downto 0) <= (x & registros(ARQ-2 downto 0));
                    case ARQ is
                        when 0 =>  -- cadena: la suma es x + registros(ARQ-1)
                            y <= registros(ARQ-1) + x;
                        when 1 =>  -- árbol: la suma es x + sumas de los registros anteriores
                            for i in ARQ-2 downto 0 loop
                                registros(i) <= registros(i+1) + registros(i);
                            end loop;
                            y <= registros(ARQ-1) + x;
                        when 2 =>  -- árbol segmentado: la suma es x + sumas de los registros anteriores
                            for i in ARQ-2 downto 0 loop
                                registros(i) <= registros(i+1) + registros(i);
                            end loop;
                            y <= registros(ARQ-1) + x;
                        when others => null; -- no hay más casos
                    end case;
                else  -- no hay una muestra en el registro x: la suma es igual a la salida anterior
                    y <= registros(ARQ-1);
                end if;
            end if;
        end process procesar_suma;

    -- señal de validez: activada cuando se ha calculado la suma
    procesar_sal_val:
        process(clk)
        begin
            if rising_edge(clk) then
                sal_val <= '0' when ent_val = '1' and registros(ARQ-1) /= registros(ARQ-2) else '1';
            end if;
        end process procesar_sal_val;

end architecture Behavioral;
