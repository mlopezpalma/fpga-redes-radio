library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;
use STD.TEXTIO.ALL;

entity secded is
    generic (
        K : integer := 64; 
        R : integer := 9; 
        N : integer := 72
    );
    port (
        clk : in std_logic;
        rst : in std_logic;
        cod_val : in std_logic;
        dato : in unsigned(K-1 downto 0);
        pal : out unsigned(N-1 downto 0);
        pal_val : out std_logic;
        dec_val : in std_logic;
        recibida : in unsigned(N-1 downto 0);
        corregido : out unsigned(K-1 downto 0);
        sindrome : out unsigned(R-1 downto 0);
        err_simple : out std_logic;
        err_doble : out std_logic;
        dec_val_sal : out std_logic
    );
end secded;

architecture Behavioral of secded is
    function posicion(i : integer) return integer is
        variable p, n : integer := -1;
    begin
        for p in 3 to N-1 loop
            if (p and (p - 1)) /= 0 then
                n := n + 1;
                if n = i then
                    return p;
                end if;
            end if;
        end loop;
        return 0;
    end function;

    function mascara(j : integer) return unsigned(N-1 downto 0) is
        variable p : integer;
    begin
        for p in 1 to N-1 loop
            if (p >> j) and 1 = 1 then
                return to_unsigned(1, N);
            end if;
        end loop;
        return to_unsigned(0, N);
    end function;

    signal d_r : unsigned(K-1 downto 0);
    signal r_r : unsigned(N-1 downto 0);
    signal cv_r, dv_r : std_logic;
    signal x : unsigned(N-1 downto 0);
    signal c : unsigned(N-1 downto 0);
    signal s : unsigned(R-1 downto 0);
    signal pg : std_logic;
    signal uno : std_logic;
    signal dos : std_logic;
    signal uno_en_s : unsigned(N-1 downto 0);
    signal arreglada : unsigned(N-1 downto 0);
    signal extraido : unsigned(K-1 downto 0);

begin
    -- Registros de entrada
    process(clk)
    begin
        if rising_edge(clk) then
            d_r <= dato;
            r_r <= recibida;
            cv_r <= cod_val and not rst;
            dv_r <= dec_val and not rst;
        end if;
    end process;

    -- Codificador: coloca los datos y calcula las R paridades y la global
    x <= (others => '0') when (position(0) = 0 or position(1) = 0 or position(2) = 0 or position(3) = 0) else dato;
    c <= x when position(0) = 0 and position(1) = 0 and position(2) = 0 and position(3) = 0 else 
         (x xor mascara(integer(log2(N))) when position(4) = 0 else 
          x xor mascara(integer(log2(N)-1)) when position(8) = 0 else
          x xor mascara(integer(log2(N)-2)) when position(16) = 0 else
          x xor mascara(integer(log2(N)-3)) when position(32) = 0 else 
          x);
    c <= c or (x xor (c(N-1 downto 1))) when position(0) /= 0 and position(1) /= 0 and position(2) /= 0 and position(3) /= 0 else
         c;

    -- Decodificador: síndrome, paridad global y corrección
    pg <= '1' when (r_r(N-1 downto K) = to_unsigned(1, N-K)) else '0';
    s <= (others => '0') when dec_val = '0' else 
         (for i in 0 to R-1 generate mascara(i)(N-1 downto 0) xor r_r(N-1 downto K) end generate);
    uno <= pg and unsigned(s) < N;
    dos <= not pg and unsigned(s) /= 0 or pg and unsigned(s) >= N;
    uno_en_s <= to_unsigned(2**unsigned(s), N);
    arreglada <= r_r xor (uno ? uno_en_s : to_unsigned(0, N));
    extraido <= (for i in 0 to K-1 generate arreglada(position(i)) end generate);

    process(clk)
    begin
        if rising_edge(clk) then
            pal <= c;
            corregido <= extraido;
            sindrome <= s;
            err_simple <= dv_r and uno;
            err_doble <= dv_r and dos;
            if rst = '1' then
                pal_val <= '0';
                dec_val_sal <= '0';
            else
                pal_val <= cv_r;
                dec_val_sal <= dv_r;
            end if;
        end if;
    end process;

end Behavioral;
