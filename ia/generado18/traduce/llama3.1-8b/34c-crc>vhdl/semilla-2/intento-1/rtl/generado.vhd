library IEEE;
use IEEE.STD_LOGIC;
use IEEE.NUMERIC_STD.ALL;
use IEEE.STD_LOGIC_UNSIGNED.ALL;
use std.textio.all;

entity crc_paralelo is
    Generic (
        W   : integer := 32; -- grado del polinomio
        D   : integer := 8;  -- bits de mensaje por ciclo
        POLY : std_logic_vector(31 downto 0) := X"04C11DB7";  -- G(x) sin el término x^W
        INIT : std_logic_vector(31 downto 0) := X"FFFFFFFF";
        XOROUT : std_logic_vector(31 downto 0) := X"FFFFFFFF";
        REFLEJADO : boolean := true;   -- 1: el bit 0 de cada palabra va primero
        RESIDUO : std_logic_vector(31 downto 0) := X"DEBB20E3" -- estado tras mensaje + CRC correctos
    );
    Port ( 
        clk     : in STD_LOGIC;
        rst     : in STD_LOGIC;
        inicio  : in STD_LOGIC;     -- primera palabra de un mensaje: parte de INIT
        dato    : in STD_LOGIC_VECTOR(D-1 downto 0);
        dato_val: in STD_LOGIC;
        crc     : out STD_LOGIC_VECTOR(W-1 downto 0);        -- CRC de lo recibido hasta ahora
        residuo_ok  : out STD_LOGIC  -- el mensaje llegó con su CRC y sin errores
    );
end crc_paralelo;

architecture Behavioral of crc_paralelo is

    function refleja(v: std_logic_vector) return std_logic_vector is
        variable result: std_logic_vector(W-1 downto 0);
    begin
        for i in W-1 downto 0 loop
            result(i) := v(W-1-i);
        end loop;
        return result;
    end function;

    constant POLY_R : std_logic_vector(31 downto 0) := refleja(POLY);

    function siguiente(s: std_logic_vector; d: in STD_LOGIC_VECTOR(D-1 downto 0)) return std_logic_vector is
        variable fb, temp: std_logic;
    begin
        for i in D-1 downto 0 loop
            if REFLEJADO then
                fb := s(0) xor d(i);
                temp := s(W-2 downto 0) & '0';
                s <= (temp(W-1 downto 1) or (fb and POLY_R)) & s(0);
            else
                fb := s(W-1) xor d(D-1-i);
                temp := '0' & s(31 downto 1);
                s <= temp or (fb and POLY);
            end if;
        end loop;
        return s;
    end function;

    signal estado : std_logic_vector(W-1 downto 0);

begin

    process(clk)
    begin
        if rising_edge(clk) then
            if rst = '1' then
                estado <= INIT;
            elsif dato_val = '1' then
                estado <= siguiente(estado, dato);
            elsif inicio = '1' then
                estado <= INIT;
            end if;
        end if;
    end process;

    crc <= estado xor XOROUT;
    residuo_ok <= (estado = RESIDUO);

end Behavioral;
