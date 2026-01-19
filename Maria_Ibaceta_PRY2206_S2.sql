SET SERVEROUTPUT ON;

VAR b_fecha_proceso DATE;
EXEC :b_fecha_proceso := SYSDATE;

DECLARE
  v_id_emp            NUMBER;
  v_run               VARCHAR2(20);
  v_nombre            VARCHAR2(100);
  v_apellido          VARCHAR2(100);
  v_estado_civil      VARCHAR2(20);
  v_sueldo_base       NUMBER;
  v_fecha_nac         DATE;
  v_fecha_ingreso     DATE;

  v_usuario           VARCHAR2(200);
  v_clave             VARCHAR2(200);

  v_anios_trab        NUMBER;
  v_contador          NUMBER := 0;
  v_total_emp         NUMBER := 0;

BEGIN
  -----------------------------------------------------------------
  -- SENTENCIA SQL 1
  -- Se trunca la tabla usando SQL dinámico para permitir reejecución
  -----------------------------------------------------------------
  EXECUTE IMMEDIATE 'TRUNCATE TABLE usuario_clave';

  -----------------------------------------------------------------
  -- SENTENCIA SQL 2
  -- Se obtiene el total de empleados a procesar
  -----------------------------------------------------------------
  SELECT COUNT(*)
  INTO v_total_emp
  FROM empleados
  WHERE id_emp BETWEEN 100 AND 320;

  -----------------------------------------------------------------
  -- SENTENCIA PL/SQL 1
  -- Bucle FOR para recorrer todos los empleados
  -----------------------------------------------------------------
  FOR r IN (
    SELECT id_emp, run, nombre, apellido, estado_civil,
           sueldo_base, fecha_nac, fecha_ingreso
    FROM empleados
    WHERE id_emp BETWEEN 100 AND 320
    ORDER BY id_emp
  ) LOOP

    v_id_emp        := r.id_emp;
    v_run           := r.run;
    v_nombre        := r.nombre;
    v_apellido      := r.apellido;
    v_estado_civil  := r.estado_civil;
    v_sueldo_base   := r.sueldo_base;
    v_fecha_nac     := r.fecha_nac;
    v_fecha_ingreso := r.fecha_ingreso;

    -----------------------------------------------------------------
    -- SENTENCIA PL/SQL 2
    -- Cálculo de años trabajados usando funciones de fecha
    -----------------------------------------------------------------
    v_anios_trab := TRUNC(MONTHS_BETWEEN(:b_fecha_proceso, v_fecha_ingreso)/12);

    -----------------------------------------------------------------
    -- Generación de nombre de usuario
    -----------------------------------------------------------------
    v_usuario :=
      LOWER(SUBSTR(v_estado_civil,1,1)) ||
      LOWER(SUBSTR(v_nombre,1,3)) ||
      LENGTH(v_nombre) || '*' ||
      SUBSTR(TO_CHAR(v_sueldo_base),-1,1) ||
      SUBSTR(v_run,-1,1) ||
      v_anios_trab;

    IF v_anios_trab < 10 THEN
      v_usuario := v_usuario || 'X';
    END IF;

    -----------------------------------------------------------------
    -- Generación de clave según reglas de negocio
    -----------------------------------------------------------------
    v_clave :=
      SUBSTR(v_run,3,1) ||
      (EXTRACT(YEAR FROM v_fecha_nac)+2) ||
      (SUBSTR(TO_CHAR(v_sueldo_base),-3,3)-1);

    IF v_estado_civil IN ('CASADO','ACUERDO') THEN
      v_clave := v_clave || LOWER(SUBSTR(v_apellido,1,2));
    ELSIF v_estado_civil IN ('DIVORCIADO','SOLTERO') THEN
      v_clave := v_clave || LOWER(SUBSTR(v_apellido,1,1)) ||
                            LOWER(SUBSTR(v_apellido,-1,1));
    ELSIF v_estado_civil = 'VIUDO' THEN
      v_clave := v_clave || LOWER(SUBSTR(v_apellido,-3,1)) ||
                            LOWER(SUBSTR(v_apellido,-2,1));
    ELSE
      v_clave := v_clave || LOWER(SUBSTR(v_apellido,-2,2));
    END IF;

    v_clave := v_clave ||
               v_id_emp ||
               TO_CHAR(:b_fecha_proceso,'MMYYYY');

    -----------------------------------------------------------------
    -- SENTENCIA SQL 3
    -- Inserción de datos en tabla USUARIO_CLAVE
    -----------------------------------------------------------------
    INSERT INTO usuario_clave
    VALUES (v_id_emp, v_run, v_nombre||' '||v_apellido,
            v_usuario, v_clave);

    v_contador := v_contador + 1;

  END LOOP;

  -----------------------------------------------------------------
  -- Control de transacción
  -----------------------------------------------------------------
  IF v_contador = v_total_emp THEN
    COMMIT;
  ELSE
    ROLLBACK;
  END IF;

END;
/
