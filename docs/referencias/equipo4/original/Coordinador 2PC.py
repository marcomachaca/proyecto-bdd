import psycopg2

# Conexiones a los nodos
SC = dict(host="localhost", port=5432, dbname="bd_santacruz", user="postgres", password="postgres")
BE = dict(host="localhost", port=5436, dbname="bd_beni", user="postgres", password="postgres")

def traspasar_inventario(id_producto, cantidad):
    conn_sc = psycopg2.connect(**SC)
    conn_be = psycopg2.connect(**BE)
    
    try:
        # FASE 1: PREPARAR
        # Santa Cruz resta el stock
        with conn_sc.cursor() as cur:
            cur.execute("BEGIN;")
            cur.execute("UPDATE inventario SET stock = stock - %s WHERE id_producto = %s;", (cantidad, id_producto))
            cur.execute("PREPARE TRANSACTION 'tx_sc';")
        
        # Beni suma el stock
        with conn_be.cursor() as cur:
            cur.execute("BEGIN;")
            cur.execute("UPDATE inventario SET stock = stock + %s WHERE id_producto = %s;", (cantidad, id_producto))
            cur.execute("PREPARE TRANSACTION 'tx_be';")

        # FASE 2: COMMIT (Si todo salió bien)
        with conn_sc.cursor() as cur:
            cur.execute("COMMIT PREPARED 'tx_sc';")
        with conn_be.cursor() as cur:
            cur.execute("COMMIT PREPARED 'tx_be';")
        print("¡Traspaso exitoso!")

    except Exception as e:
        # SI HAY FALLO (ej. se cae Beni), HACEMOS ROLLBACK
        print(f"Error: {e}. Haciendo Rollback automático...")
        conn_sc.rollback()
        conn_be.rollback()
        # Deshacemos la preparación
        with conn_sc.cursor() as cur:
            cur.execute("ROLLBACK PREPARED 'tx_sc';")
    finally:
        conn_sc.close()
        conn_be.close()

# Prueba
traspasar_inventario(id_producto=101, cantidad=10)