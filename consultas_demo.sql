-- 1. Llaves foraneas: con que tablas se relaciona TRX_ENVIO
SELECT fk.name AS llave_foranea, tp.name AS tabla_hija, cp.name AS columna, tr.name AS tabla_padre
FROM sys.foreign_keys fk
JOIN sys.foreign_key_columns fkc ON fkc.constraint_object_id = fk.object_id
JOIN sys.tables tp ON tp.object_id = fk.parent_object_id
JOIN sys.columns cp ON cp.object_id = fkc.parent_object_id AND cp.column_id = fkc.parent_column_id
JOIN sys.tables tr ON tr.object_id = fk.referenced_object_id
WHERE tp.name = 'TRX_ENVIO' OR tr.name = 'TRX_ENVIO'
ORDER BY tabla_padre;

GO
-- 2. JOIN: cada envio con su cliente, destinatario y tarifa
SELECT e.numero_guia, c.nombres_razon_social AS cliente, d.nombres_razon_social AS destinatario, t.precio_base
FROM TRX_ENVIO e
JOIN MAE_CLIENTE c ON c.id_cliente = e.id_cliente
JOIN MAE_DESTINATARIO d ON d.id_destinatario = e.id_destinatario
JOIN MAE_TARIFA t ON t.id_tarifa = e.id_tarifa;

GO
-- 3. Uno a muchos (1:N): cuantos envios tiene cada cliente
SELECT c.nombres_razon_social AS cliente, COUNT(e.id_envio) AS total_envios
FROM MAE_CLIENTE c
LEFT JOIN TRX_ENVIO e ON e.id_cliente = c.id_cliente
GROUP BY c.nombres_razon_social
ORDER BY total_envios DESC;

GO
-- 4. Un envio y sus paquetes (TRX_ENVIO 1 : N TRX_PAQUETE)
SELECT e.numero_guia, p.descripcion_contenido, p.peso_kg
FROM TRX_ENVIO e
JOIN TRX_PAQUETE p ON p.id_envio = e.id_envio
WHERE e.numero_guia = 'G3-20261028-0001';

GO
-- 5. Integridad referencial: asignar un cliente que no existe (debe dar error)
UPDATE TRX_ENVIO SET id_cliente = 9999 WHERE id_envio = 1;
