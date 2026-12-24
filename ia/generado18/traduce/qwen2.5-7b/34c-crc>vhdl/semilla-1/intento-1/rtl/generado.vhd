library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity crc_paralelo is
    generic (
        W : positive := 32;                       -- grado del polinomio
        D : positive := 8;                        -- bits de mensaje por ciclo
        POLY : unsigned(W-1 downto 0) := x"04C11DB7";  -- G(x) sin el término x^W
        INIT : unsigned(W-1 downto 0) := x"FFFFFFFF";
        XOROUT : unsigned(W-1 downto 0) := x"FFFFFFFF";
        REFLEJADO : boolean := true;                -- 1: el bit 0 de cada palabra va primero
        RESIDUO : unsigned(W-1 downto 0) := x"DEBB20E3" -- estado tras mensaje + CRC correctos
    );
    port (
        clk : in std_logic;
        rst : in std_logic;
        inicio : in std_logic;     -- primera palabra de un mensaje: parte de INIT
        dato : in unsigned(D-1 downto 0);
        dato_val : in std_logic;
        crc : out unsigned(W-1 downto 0);        -- CRC de lo recibido hasta ahora
        residuo_ok : out std_logic              -- el mensaje llegó con su CRC y sin errores
    );
end entity crc_paralelo;

architecture Behavioral of crc_paralelo is
    function refleja (v : unsigned(W-1 downto 0)) return unsigned is
        variable i : integer;
        variable res : unsigned(W-1 downto 0);
    begin
        for i in 0 to W-1 loop
            res(i) := v(W-1-i);
        end loop;
        return res;
    end function refleja;

    constant POLY_R : unsigned(W-1 downto 0) := refleja(POLY);

    signal estado : unsigned(W-1 downto 0) := (others => '0');

begin
    base <= INIT when inicio = '1' else estado;
    
    process(clk)
    begin
        if rising_edge(clk) then
            if rst = '1' then
                estado <= INIT;
            elsif dato_val = '1' then
                estado <= siguiente(base, to_unsigned(to_integer(dato), D));
            elsif inicio = '1' then
                estado <= INIT;
            end if;
        end if;
    end process;

    crc <= estado xor XOROUT;
    residuo_ok <= (estado = RESIDUO);

    function siguiente (s : unsigned(W-1 downto 0); d : unsigned(D-1 downto 0)) return unsigned is
        variable i, fb : integer;
        variable s_temp : unsigned(W-1 downto 0);
    begin
        s_temp := s;
        for i in 0 to D-1 loop
            if REFLEJADO then
                fb := s_temp(0) xor d(i);
                s_temp := (s_temp >> 1) xor (fb and POLY_R);
            else
                fb := s_temp(W-1) xor d(D-1-i);
                s_temp := (s_temp << 1) xor (fb and POLY);
            end if;
        end loop;
        return s_temp;
    end function siguiente;

end architecture Behavioral;
