library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;
use STD.TEXTIO.ALL;

entity fir_ts is
    generic (
        N         : integer := 41; 
        WX        : integer := 16; 
        WC        : integer := 18; 
        FRAC      : integer := 17; 
        WA        : integer := 34; 
        WO        : integer := 16; 
        SIMETRICO : integer := 1;
        COEF      : string := "fir_coef.hex"
    );
    port (
        clk   : in  std_logic;
        rst   : in  std_logic;
        x     : in  signed(WX-1 downto 0);
        x_val : in  std_logic;
        y     : out signed(WO-1 downto 0);
        y_val : out std_logic
    );
end entity fir_ts;

architecture Behavioral of fir_ts is
    constant M : integer := if_then_else(SIMETRICO = 1, (N + 1) / 2, N); 
    constant WP : integer := WX + WC; 
    signal c : signed(WC-1 downto 0)(0 to N-1);
    signal xr : signed(WX-1 downto 0);
    signal p : signed(WP-1 downto 0)(0 to M-1);
    signal s : signed(WA-1 downto 0)(0 to N-1);
    signal v1, v2, v3 : std_logic;

begin
    -- Lee los coeficientes desde el archivo hex
    read_coef: process(clk)
        file coef_file : text open read_mode => COEF;
        variable line_data : line;
        variable c_value  : signed(WC-1 downto 0);
    begin
        if rising_edge(clk) then
            if rst = '1' then
                for i in 0 to N-1 loop
                    s(i) <= (others => '0');
                end loop;
                v1 <= '0';
                v2 <= '0';
                v3 <= '0';
                y_val <= '0';
            else
                if not endfile(coef_file) then
                    readline(coef_file, line_data);
                    read(line_data, c_value);
                    for i in 0 to N-1 loop
                        if (SIMETRICO = 1 and i >= M) or i < M then
                            c(i) <= c_value;
                        end if;
                    end loop;
                end if;
            end if;
        end if;
    end process read_coef;

    -- Etapa de multiplicación
    gen_mul: for k in 0 to M-1 generate
        process(clk)
        begin
            if rising_edge(clk) then
                p(k*WP + WP-1 downto k*WP) <= signed(xr) * c(k);
            end if;
        end process;
    end generate gen_mul;

    -- Etapa de suma parcial
    gen_suma: for k in 0 to N-1 generate
        signal pk, sig : signed(WA-1 downto 0);
        begin
            localparam J = (k < M) ? k : N - 1 - k;   -- producto compartido
            if (k == N - 1) then
                assign sig <= to_signed(0, WA);
            else
                sig <= s((k+1)*WA + WA-1 downto (k+1)*WA);
            end if;
            
            process(clk)
            begin
                if rising_edge(clk) then
                    if rst = '1' then
                        s(k*WA + WA-1 downto k*WA) <= (others => '0');
                    elsif v2 = '1' then
                        s(k*WA + WA-1 downto k*WA) <= sig + pk;
                    end if;
                end if;
            end process;
            
            pk <= to_signed(0, WP); -- Inicializar para evitar errores
        end generate gen_suma;

    -- Etapa de redondeo y saturación
    s0  <= signed(s(0 to WA-1));
    rnd <= (others => '1') after 0 ns; -- Redondeo al más cercano
    r   <= (s0 + rnd) >>> FRAC;
    
    YMAX <= (2**WO - 1) * '1';
    YMIN <= -(2**(WO-1)) * '1';
    
    process(clk)
    begin
        if rising_edge(clk) then
            xr <= x;
            v1 <= x_val;
            v2 <= v1 and v3; -- Validez etapa 2
            v3 <= v2; -- Validez etapa 3
            
            y_val <= v3;
            
            if r > YMAX then
                y <= YMAX(WO-1 downto 0);
            elsif r < YMIN then
                y <= YMIN(WO-1 downto 0);
            else
                y <= r(WO-1 downto 0);
            end if;
        end if;
    end process;
end architecture Behavioral;
