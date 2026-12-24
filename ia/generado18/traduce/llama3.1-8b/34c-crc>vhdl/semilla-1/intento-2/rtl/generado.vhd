library IEEE;
use IEEE.STD_LOGIC.ALL;
use IEEE.NUMERIC_STD.ALL;

entity crc_paralelo is
    Generic (
        W : natural := 32; -- grado del polinomio
        D : natural := 8; -- bits de mensaje por ciclo
        POLY : std_logic_vector(31 downto 0) := X"04C11DB7"; -- G(x) sin el término x^W
        INIT : std_logic_vector(31 downto 0) := (others => '1');
        XOROUT : std_logic_vector(31 downto 0) := (others => '1');
        REFLEJADO : boolean := true; -- 1: el bit 0 de cada palabra va primero
        RESIDUO : std_logic_vector(31 downto 0) := X"DEBB20E3"
    );
    Port (
        clk : in STD_LOGIC;
        rst : in STD_LOGIC;
        inicio : in STD_LOGIC; -- primera palabra de un mensaje: parte de INIT
        dato : in STD_LOGIC_VECTOR(D-1 downto 0);
        dato_val : in STD_LOGIC;
        crc : out STD_LOGIC_VECTOR(W-1 downto 0); -- CRC de lo recibido hasta ahora
        residuo_ok : out STD_LOGIC -- el mensaje llegó con su CRC y sin errores
    );
end crc_paralelo;

architecture Behavioral of crc_paralelo is

    function refleja(v : in std_logic_vector) return std_logic_vector is
        variable i : integer;
        variable resultado : std_logic_vector(31 downto 0);
    begin
        for i in 0 to W-1 loop
            resultado(W-1-i) := v(i);
        end loop;
        return resultado;
    end function;

    constant POLY_R : std_logic_vector(31 downto 0) := refleja(POLY);

    function siguiente(s : in std_logic_vector; d : in STD_LOGIC_VECTOR(D-1 downto 0)) return std_logic_vector is
        variable i : integer;
        variable fb : boolean;
        variable resultado : std_logic_vector(31 downto 0);
    begin
        resultado := s;
        for i in 0 to D-1 loop
            if REFLEJADO then -- desplaza a la derecha
                fb := resultado(0) xor d(i);
                resultado := (resultado(W-2 downto 0) & '0') xor ((fb and POLY_R(D-1)) or (not fb and '1'));
            else -- desplaza a la izquierda
                fb := resultado(W-1) xor d(D-1-i);
                resultado := ('0' & resultado(31 downto 1)) xor ((fb and POLY(D-1)) or (not fb and '1'));
            end if;
        end loop;
        return resultado;
    end function;

    signal estado : std_logic_vector(W-1 downto 0);

begin

    process(clk)
    begin
        if rst = '1' then
            estado <= INIT;
        elsif rising_edge(clk) then
            if dato_val = '1' then
                estado <= siguiente(estado, dato);
            elsif inicio = '1' then
                estado <= INIT;
            end if;
        end if;
    end process;

    crc <= estado xor XOROUT;
    residuo_ok <= (estado = RESIDUO);

end Behavioral;
