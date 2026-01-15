SET SERVEROUTPUT ON;

/* ====================================
CASO: MODULO DE SEGURIDAD
OBJETIVO: GENERAR CREDENCIALES ITERANDO POR RANGO DE IDS
=======================================*/

--1.- VARIABLE BIND PARA LA FECHA DE INGRESO
VARIABLE b_fecha_proceso VARCHAR2(10);
EXEC :b_fecha_proceso := '15/07/2024';

DECLARE
    --2.- VARIABLES PARA DATOS DEL EMPLEADO
    v_run   empleado.NUMRUN_EMP%TYPE;
    v_dv    empleado.DVRUN_EMP%TYPE;
    v_pnombre empleado.PNOMBRE_EMP%TYPE;
    v_snombre empleado.SNOMBRE_EMP%TYPE;
    v_appaterno empleado.APPATERNO_EMP%TYPE;
    v_apmaterno empleado.APMATERNO_EMP%TYPE;
    v_fec_nac   empleado.FECHA_NAC%TYPE;
    v_fec_cont  empleado.FECHA_CONTRATO%TYPE;
    v_sueldo    empleado.SUELDO_BASE%TYPE;
    v_id_emp    empleado.ID_EMP%TYPE;
    v_nom_est_civil estado_civil.nombre_estado_civil%TYPE;
    
    --3. VARIAVLES PARA LOS CALCULOS, LOGICA DE NEGOCIO
    v_usuario   VARCHAR2(100);
    v_clave     VARCHAR2(100);
    v_nombre_completo VARCHAR2 (100); -- variable para el nombre completo 
    
    --4. VARIABLES DE CONTROL DE BUCLE
    v_id_actual NUMBER := 100; -- INICIO DEL RANFO 
    v_id_fin    NUMBER := 320; -- FIN DEL RANGO
    
    --VARIABLES AUXILIARES
    
    v_largo_nombre  NUMBER;
    v_antiguedad    NUMBER;
    v_letra_civil   CHAR(1);
    v_letra_clave   CHAR(1);
    v_parte_sueldo  NUMBER;
    v_existe_emp    NUMBER;     --ESTE ES PARA VALIDAR SI EL ID EXISTE
    
    
BEGIN
    --PASO 1: LIMPIEZA DE LA TABLA DE DESTINO (USUARIO_CLAVE)
    EXECUTE IMMEDIATE 'TRUNCATE TABLE USUARIO_CLAVE';
    DBMS_OUTPUT.PUT_LINE('LIMPIEZA DE LA TABLA USUARIO_CLAVE REALIZADA');
    
    --PASO2: INICIO DEL BUCLE 
    WHILE v_id_actual <= v_id_fin LOOP
        
        --VALIDAMOS SI EL EMPLEADO EXISTE ANTES DE INTENTAR LEERLO
        SELECT COUNT(*) INTO v_existe_emp
        FROM EMPLEADO
        WHERE id_emp = v_id_actual;
        
        IF v_existe_emp > 0 THEN
        
            -- A. OBTENEMOS DATOS, Y REALIZAMOS EL JOIN DIRECTAMENTE EN LA CONSULTA DEL EMPLEADO ACTUYAL
            SELECT e.NUMRUN_EMP, e.DVRUN_EMP, e.PNOMBRE_EMP, e.SNOMBRE_EMP, e.APPATERNO_EMP, e.APMATERNO_EMP, e.FECHA_NAC, e.FECHA_CONTRATO, e.SUELDO_BASE, ec.NOMBRE_ESTADO_CIVIL
            INTO v_run,v_dv,v_pnombre, v_snombre,v_appaterno,v_apmaterno,v_fec_nac,v_fec_cont,v_sueldo,v_nom_est_civil
            FROM EMPLEADO e
            JOIN estado_civil ec ON e.id_estado_civil = ec.id_estado_civil
            WHERE e.id_emp = v_id_actual;
            /*====================================
            --LOGICA DE USUARIO
            ====================================*/
            v_letra_civil := LOWER(SUBSTR(v_nom_est_civil, 1,1));
            v_largo_nombre := LENGTH(v_pnombre);
            v_antiguedad := TRUNC(MONTHS_BETWEEN(SYSDATE, v_fec_cont)/12);
            
            v_usuario := v_letra_civil ||
                         SUBSTR(v_pnombre,1,3) || v_largo_nombre || '*' ||
                         SUBSTR(TO_CHAR(v_sueldo),-1,1) || v_dv || v_antiguedad;
            IF v_antiguedad < 10 THEN
                v_usuario := v_usuario || 'X';
            END IF;
            
            /*====================================
            --LOGICA PARA LA CLAVE
            ====================================*/
            v_parte_sueldo := TO_NUMBER(SUBSTR(TO_CHAR(v_sueldo),-3,3)) -1;
            --SE DETERMINA MEDIANTE EL ESTADO CIVIL
            CASE v_nom_est_civil
                WHEN 'CASADO' THEN v_letra_clave := SUBSTR(v_appaterno,1 ,1);
                WHEN 'DIVORCIADO' THEN v_letra_clave := SUBSTR(v_appaterno,-1,1);
                WHEN 'VIUDO' THEN v_letra_clave := SUBSTR(v_appaterno, 2, 1);
                ELSE v_letra_clave := SUBSTR(v_appaterno, 3, 1);
            END CASE;
            
            v_clave := SUBSTR(TO_CHAR(v_run), 3, 1) || (TO_NUMBER(TO_CHAR(v_fec_nac, 'YYYY'))+2) || v_parte_sueldo || v_letra_clave || v_id_actual || TO_CHAR(TO_DATE(:b_fecha_proceso, 'DD/MM/YYYY'), 'MMYYYY');
                        
            --ARMAMO EL NOMBRE COMPLETO, SI EL NOMBRE ES NULO, QUEDARA UN ESPACIO DOBLE
            v_nombre_completo := v_pnombre || ' ' || v_snombre || ' ' || v_appaterno || ' ' || v_apmaterno;
            
            --INSERTAMOS EN LA TABLA CORRESPONDIENTE
            INSERT INTO usuario_clave 
            (id_emp, numrun_emp, dvrun_emp, nombre_empleado, nombre_usuario, clave_usuario)
            VALUES 
            (v_id_actual, v_run, v_dv, v_nombre_completo, v_usuario, v_clave );
            
        END IF;
            
        v_id_actual := v_id_actual + 1;
    END LOOP;
    COMMIT;
    DBMS_OUTPUT.PUT_LINE('FINALIZANDO PROCESO');
EXCEPTION
    WHEN OTHERS THEN
        DBMS_OUTPUT.PUT_LINE('ERROR: ' || SQLERRM);
        ROLLBACK;
END;
/
SELECT * FROM usuario_clave;

    
    
    
