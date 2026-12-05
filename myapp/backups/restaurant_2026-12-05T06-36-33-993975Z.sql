/*M!999999\- enable the sandbox mode */ 
-- MariaDB dump 10.20-11.8.9-MariaDB, for debian-linux-gnu (aarch64)
--
-- Host: db    Database: restaurant_pos
-- ------------------------------------------------------
-- Server version	8.4.13

/*!40101 SET @OLD_CHARACTER_SET_CLIENT=@@CHARACTER_SET_CLIENT */;
/*!40101 SET @OLD_CHARACTER_SET_RESULTS=@@CHARACTER_SET_RESULTS */;
/*!40101 SET @OLD_COLLATION_CONNECTION=@@COLLATION_CONNECTION */;
/*!40101 SET NAMES utf8mb4 */;
/*!40103 SET @OLD_TIME_ZONE=@@TIME_ZONE */;
/*!40103 SET TIME_ZONE='+00:00' */;
/*!40014 SET @OLD_UNIQUE_CHECKS=@@UNIQUE_CHECKS, UNIQUE_CHECKS=0 */;
/*!40014 SET @OLD_FOREIGN_KEY_CHECKS=@@FOREIGN_KEY_CHECKS, FOREIGN_KEY_CHECKS=0 */;
/*!40101 SET @OLD_SQL_MODE=@@SQL_MODE, SQL_MODE='NO_AUTO_VALUE_ON_ZERO' */;
/*M!100616 SET @OLD_NOTE_VERBOSITY=@@NOTE_VERBOSITY, NOTE_VERBOSITY=0 */;

--
-- Table structure for table `activity_logs`
--

DROP TABLE IF EXISTS `activity_logs`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8mb4 */;
CREATE TABLE `activity_logs` (
  `log_id` bigint NOT NULL AUTO_INCREMENT,
  `user_id` bigint DEFAULT NULL,
  `action` varchar(100) NOT NULL,
  `entity_type` varchar(100) DEFAULT NULL,
  `entity_id` bigint DEFAULT NULL,
  `details` json DEFAULT NULL,
  `created_at` datetime DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (`log_id`),
  KEY `user_id` (`user_id`),
  CONSTRAINT `activity_logs_ibfk_1` FOREIGN KEY (`user_id`) REFERENCES `users` (`user_id`) ON DELETE SET NULL
) ENGINE=InnoDB AUTO_INCREMENT=23 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `activity_logs`
--

SET @OLD_AUTOCOMMIT=@@AUTOCOMMIT, @@AUTOCOMMIT=0;
LOCK TABLES `activity_logs` WRITE;
/*!40000 ALTER TABLE `activity_logs` DISABLE KEYS */;
INSERT INTO `activity_logs` VALUES
(2,NULL,'PUBLIC_ORDER','orders',2,'{\"table_id\": 2, \"item_count\": 1, \"order_code\": \"KH-1796287829171-863\", \"total_amount\": 10800.0}','2026-12-03 08:50:29'),
(3,NULL,'PUBLIC_ORDER','orders',3,'{\"table_id\": 2, \"item_count\": 1, \"order_code\": \"KH-1796288456084-563\", \"total_amount\": 10800.0}','2026-12-03 09:00:56'),
(4,NULL,'PUBLIC_ORDER','orders',4,'{\"table_id\": 2, \"item_count\": 1, \"order_code\": \"KH-1796348775722-774\", \"total_amount\": 10800.0}','2026-12-04 01:46:15'),
(5,NULL,'PUBLIC_ORDER','orders',5,'{\"table_id\": 2, \"item_count\": 1, \"order_code\": \"KH-1796348777744-713\", \"total_amount\": 10800.0}','2026-12-04 01:46:17'),
(6,NULL,'PUBLIC_ORDER','orders',6,'{\"table_id\": 2, \"item_count\": 1, \"order_code\": \"KH-1796351611346-487\", \"total_amount\": 10800.0}','2026-12-04 02:33:31'),
(7,NULL,'PUBLIC_ORDER','orders',7,'{\"table_id\": 2, \"item_count\": 1, \"order_code\": \"KH-1796354952676-153\", \"total_amount\": 10800.0}','2026-12-04 03:29:12'),
(10,NULL,'PUBLIC_ORDER','orders',10,'{\"table_id\": 2, \"item_count\": 1, \"order_code\": \"KH-1796356049678-109\", \"total_amount\": 10800.0}','2026-12-04 10:47:29'),
(11,NULL,'PUBLIC_ORDER','orders',11,'{\"table_id\": 2, \"item_count\": 1, \"order_code\": \"KH-1796356853922-135\", \"total_amount\": 10800.0}','2026-12-04 11:00:53'),
(12,NULL,'PUBLIC_ORDER','orders',12,'{\"table_id\": 2, \"item_count\": 1, \"order_code\": \"KH-1796356918489-394\", \"total_amount\": 21600.0}','2026-12-04 11:01:58'),
(13,NULL,'PUBLIC_ORDER','orders',13,'{\"table_id\": 2, \"item_count\": 1, \"order_code\": \"KH-1796374945837-420\", \"total_amount\": 10800.0}','2026-12-04 16:02:25'),
(14,NULL,'PUBLIC_ORDER','orders',14,'{\"table_id\": 2, \"item_count\": 1, \"order_code\": \"KH-1796375211875-559\", \"total_amount\": 10800.0}','2026-12-04 16:06:51'),
(15,NULL,'PUBLIC_ORDER','orders',15,'{\"table_id\": 2, \"item_count\": 1, \"order_code\": \"KH-1796375226600-783\", \"total_amount\": 10800.0}','2026-12-04 16:07:06'),
(16,NULL,'PUBLIC_ORDER','orders',16,'{\"table_id\": 2, \"item_count\": 1, \"order_code\": \"KH-1796376159268-621\", \"total_amount\": 21600.0}','2026-12-04 16:22:39'),
(17,NULL,'PUBLIC_ORDER','orders',17,'{\"table_id\": 5, \"item_count\": 1, \"order_code\": \"KH-1336\", \"total_amount\": 10800.0}','2026-12-04 16:59:20'),
(18,1,'POS_ORDER','orders',18,'{\"table_id\": 5, \"order_code\": \"POS-3534\", \"checked_out\": false, \"total_amount\": 21600.0}','2026-12-04 17:03:31'),
(19,1,'POS_ORDER','orders',19,'{\"table_id\": 4, \"order_code\": \"POS-6882\", \"checked_out\": false, \"total_amount\": 21600.0}','2026-12-04 17:04:28'),
(20,NULL,'PUBLIC_ORDER','orders',20,'{\"table_id\": 2, \"item_count\": 1, \"order_code\": \"KH-5823\", \"total_amount\": 10800.0}','2026-12-04 17:18:11'),
(21,NULL,'PUBLIC_ORDER','orders',21,'{\"table_id\": 4, \"item_count\": 1, \"order_code\": \"KH-9298\", \"total_amount\": 10800.0}','2026-12-04 17:23:33'),
(22,NULL,'PUBLIC_ORDER','orders',22,'{\"table_id\": 5, \"item_count\": 1, \"order_code\": \"KH-5884\", \"total_amount\": 10800.0}','2026-12-04 17:40:19');
/*!40000 ALTER TABLE `activity_logs` ENABLE KEYS */;
UNLOCK TABLES;
COMMIT;
SET AUTOCOMMIT=@OLD_AUTOCOMMIT;

--
-- Table structure for table `backup_logs`
--

DROP TABLE IF EXISTS `backup_logs`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8mb4 */;
CREATE TABLE `backup_logs` (
  `backup_id` bigint NOT NULL AUTO_INCREMENT,
  `action` enum('EXPORT','IMPORT') NOT NULL,
  `path` varchar(300) DEFAULT NULL,
  `status` varchar(20) DEFAULT NULL,
  `created_by` bigint DEFAULT NULL,
  `created_at` datetime DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (`backup_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `backup_logs`
--

SET @OLD_AUTOCOMMIT=@@AUTOCOMMIT, @@AUTOCOMMIT=0;
LOCK TABLES `backup_logs` WRITE;
/*!40000 ALTER TABLE `backup_logs` DISABLE KEYS */;
/*!40000 ALTER TABLE `backup_logs` ENABLE KEYS */;
UNLOCK TABLES;
COMMIT;
SET AUTOCOMMIT=@OLD_AUTOCOMMIT;

--
-- Table structure for table `categories`
--

DROP TABLE IF EXISTS `categories`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8mb4 */;
CREATE TABLE `categories` (
  `category_id` bigint NOT NULL AUTO_INCREMENT,
  `category_name` varchar(150) NOT NULL,
  `parent_id` bigint DEFAULT NULL,
  `food_type` enum('FOOD','DRINK','OTHER') DEFAULT 'FOOD',
  `tax_rate_id` bigint DEFAULT NULL,
  `description` text,
  `is_active` tinyint(1) DEFAULT '1',
  PRIMARY KEY (`category_id`),
  KEY `parent_id` (`parent_id`),
  KEY `tax_rate_id` (`tax_rate_id`),
  CONSTRAINT `categories_ibfk_1` FOREIGN KEY (`parent_id`) REFERENCES `categories` (`category_id`) ON DELETE SET NULL,
  CONSTRAINT `categories_ibfk_2` FOREIGN KEY (`tax_rate_id`) REFERENCES `tax_rates` (`tax_rate_id`) ON DELETE SET NULL
) ENGINE=InnoDB AUTO_INCREMENT=4 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `categories`
--

SET @OLD_AUTOCOMMIT=@@AUTOCOMMIT, @@AUTOCOMMIT=0;
LOCK TABLES `categories` WRITE;
/*!40000 ALTER TABLE `categories` DISABLE KEYS */;
INSERT INTO `categories` VALUES
(2,'Táo',NULL,'FOOD',2,NULL,1);
/*!40000 ALTER TABLE `categories` ENABLE KEYS */;
UNLOCK TABLES;
COMMIT;
SET AUTOCOMMIT=@OLD_AUTOCOMMIT;

--
-- Table structure for table `coupon_usages`
--

DROP TABLE IF EXISTS `coupon_usages`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8mb4 */;
CREATE TABLE `coupon_usages` (
  `usage_id` bigint NOT NULL AUTO_INCREMENT,
  `coupon_id` bigint NOT NULL,
  `order_id` bigint NOT NULL,
  `customer_id` bigint DEFAULT NULL,
  `used_at` datetime DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (`usage_id`),
  KEY `coupon_id` (`coupon_id`),
  KEY `order_id` (`order_id`),
  KEY `customer_id` (`customer_id`),
  CONSTRAINT `coupon_usages_ibfk_1` FOREIGN KEY (`coupon_id`) REFERENCES `coupons` (`coupon_id`),
  CONSTRAINT `coupon_usages_ibfk_2` FOREIGN KEY (`order_id`) REFERENCES `orders` (`order_id`),
  CONSTRAINT `coupon_usages_ibfk_3` FOREIGN KEY (`customer_id`) REFERENCES `customers` (`customer_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `coupon_usages`
--

SET @OLD_AUTOCOMMIT=@@AUTOCOMMIT, @@AUTOCOMMIT=0;
LOCK TABLES `coupon_usages` WRITE;
/*!40000 ALTER TABLE `coupon_usages` DISABLE KEYS */;
/*!40000 ALTER TABLE `coupon_usages` ENABLE KEYS */;
UNLOCK TABLES;
COMMIT;
SET AUTOCOMMIT=@OLD_AUTOCOMMIT;

--
-- Table structure for table `coupons`
--

DROP TABLE IF EXISTS `coupons`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8mb4 */;
CREATE TABLE `coupons` (
  `coupon_id` bigint NOT NULL AUTO_INCREMENT,
  `code` varchar(30) NOT NULL,
  `discount_type` enum('PERCENT','AMOUNT') NOT NULL,
  `discount_value` decimal(15,2) NOT NULL,
  `min_order` decimal(15,2) DEFAULT '0.00',
  `start_date` date DEFAULT NULL,
  `end_date` date DEFAULT NULL,
  `max_uses` int DEFAULT '0',
  `used_count` int DEFAULT '0',
  `is_active` tinyint(1) DEFAULT '1',
  PRIMARY KEY (`coupon_id`),
  UNIQUE KEY `code` (`code`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `coupons`
--

SET @OLD_AUTOCOMMIT=@@AUTOCOMMIT, @@AUTOCOMMIT=0;
LOCK TABLES `coupons` WRITE;
/*!40000 ALTER TABLE `coupons` DISABLE KEYS */;
/*!40000 ALTER TABLE `coupons` ENABLE KEYS */;
UNLOCK TABLES;
COMMIT;
SET AUTOCOMMIT=@OLD_AUTOCOMMIT;

--
-- Table structure for table `customers`
--

DROP TABLE IF EXISTS `customers`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8mb4 */;
CREATE TABLE `customers` (
  `customer_id` bigint NOT NULL AUTO_INCREMENT,
  `full_name` varchar(150) NOT NULL,
  `phone` varchar(20) DEFAULT NULL,
  `email` varchar(150) DEFAULT NULL,
  `created_at` datetime DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (`customer_id`),
  UNIQUE KEY `phone` (`phone`)
) ENGINE=InnoDB AUTO_INCREMENT=2 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `customers`
--

SET @OLD_AUTOCOMMIT=@@AUTOCOMMIT, @@AUTOCOMMIT=0;
LOCK TABLES `customers` WRITE;
/*!40000 ALTER TABLE `customers` DISABLE KEYS */;
/*!40000 ALTER TABLE `customers` ENABLE KEYS */;
UNLOCK TABLES;
COMMIT;
SET AUTOCOMMIT=@OLD_AUTOCOMMIT;

--
-- Table structure for table `devices`
--

DROP TABLE IF EXISTS `devices`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8mb4 */;
CREATE TABLE `devices` (
  `device_id` bigint NOT NULL AUTO_INCREMENT,
  `device_name` varchar(100) NOT NULL,
  `device_type` varchar(30) DEFAULT NULL,
  `ip_address` varchar(50) DEFAULT NULL,
  `is_active` tinyint(1) DEFAULT '1',
  PRIMARY KEY (`device_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `devices`
--

SET @OLD_AUTOCOMMIT=@@AUTOCOMMIT, @@AUTOCOMMIT=0;
LOCK TABLES `devices` WRITE;
/*!40000 ALTER TABLE `devices` DISABLE KEYS */;
/*!40000 ALTER TABLE `devices` ENABLE KEYS */;
UNLOCK TABLES;
COMMIT;
SET AUTOCOMMIT=@OLD_AUTOCOMMIT;

--
-- Table structure for table `dining_tables`
--

DROP TABLE IF EXISTS `dining_tables`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8mb4 */;
CREATE TABLE `dining_tables` (
  `table_id` bigint NOT NULL AUTO_INCREMENT,
  `area_id` bigint NOT NULL,
  `table_name` varchar(50) NOT NULL,
  `capacity` int DEFAULT '4',
  `status` enum('AVAILABLE','OCCUPIED','RESERVED','DISABLED') DEFAULT 'AVAILABLE',
  PRIMARY KEY (`table_id`),
  UNIQUE KEY `area_id` (`area_id`,`table_name`),
  CONSTRAINT `dining_tables_ibfk_1` FOREIGN KEY (`area_id`) REFERENCES `table_areas` (`area_id`)
) ENGINE=InnoDB AUTO_INCREMENT=6 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `dining_tables`
--

SET @OLD_AUTOCOMMIT=@@AUTOCOMMIT, @@AUTOCOMMIT=0;
LOCK TABLES `dining_tables` WRITE;
/*!40000 ALTER TABLE `dining_tables` DISABLE KEYS */;
INSERT INTO `dining_tables` VALUES
(2,2,'1',4,'AVAILABLE'),
(4,3,'2',6,'AVAILABLE'),
(5,4,'5',2,'AVAILABLE');
/*!40000 ALTER TABLE `dining_tables` ENABLE KEYS */;
UNLOCK TABLES;
COMMIT;
SET AUTOCOMMIT=@OLD_AUTOCOMMIT;

--
-- Table structure for table `happy_hour_products`
--

DROP TABLE IF EXISTS `happy_hour_products`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8mb4 */;
CREATE TABLE `happy_hour_products` (
  `happy_hour_id` bigint NOT NULL,
  `product_id` bigint NOT NULL,
  PRIMARY KEY (`happy_hour_id`,`product_id`),
  KEY `product_id` (`product_id`),
  CONSTRAINT `happy_hour_products_ibfk_1` FOREIGN KEY (`happy_hour_id`) REFERENCES `happy_hours` (`happy_hour_id`) ON DELETE CASCADE,
  CONSTRAINT `happy_hour_products_ibfk_2` FOREIGN KEY (`product_id`) REFERENCES `products` (`product_id`) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `happy_hour_products`
--

SET @OLD_AUTOCOMMIT=@@AUTOCOMMIT, @@AUTOCOMMIT=0;
LOCK TABLES `happy_hour_products` WRITE;
/*!40000 ALTER TABLE `happy_hour_products` DISABLE KEYS */;
/*!40000 ALTER TABLE `happy_hour_products` ENABLE KEYS */;
UNLOCK TABLES;
COMMIT;
SET AUTOCOMMIT=@OLD_AUTOCOMMIT;

--
-- Table structure for table `happy_hours`
--

DROP TABLE IF EXISTS `happy_hours`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8mb4 */;
CREATE TABLE `happy_hours` (
  `happy_hour_id` bigint NOT NULL AUTO_INCREMENT,
  `name` varchar(100) NOT NULL,
  `start_time` time NOT NULL,
  `end_time` time NOT NULL,
  `weekdays` varchar(20) DEFAULT '1,2,3,4,5,6,7',
  `discount_percent` decimal(5,2) DEFAULT '0.00',
  `is_active` tinyint(1) DEFAULT '1',
  PRIMARY KEY (`happy_hour_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `happy_hours`
--

SET @OLD_AUTOCOMMIT=@@AUTOCOMMIT, @@AUTOCOMMIT=0;
LOCK TABLES `happy_hours` WRITE;
/*!40000 ALTER TABLE `happy_hours` DISABLE KEYS */;
/*!40000 ALTER TABLE `happy_hours` ENABLE KEYS */;
UNLOCK TABLES;
COMMIT;
SET AUTOCOMMIT=@OLD_AUTOCOMMIT;

--
-- Table structure for table `inventory_transactions`
--

DROP TABLE IF EXISTS `inventory_transactions`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8mb4 */;
CREATE TABLE `inventory_transactions` (
  `txn_id` bigint NOT NULL AUTO_INCREMENT,
  `product_id` bigint NOT NULL,
  `change_qty` decimal(12,2) NOT NULL,
  `txn_type` enum('IN','OUT','ADJUST','SALE') NOT NULL,
  `order_id` bigint DEFAULT NULL,
  `created_at` datetime DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (`txn_id`),
  KEY `product_id` (`product_id`),
  CONSTRAINT `inventory_transactions_ibfk_1` FOREIGN KEY (`product_id`) REFERENCES `products` (`product_id`)
) ENGINE=InnoDB AUTO_INCREMENT=22 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `inventory_transactions`
--

SET @OLD_AUTOCOMMIT=@@AUTOCOMMIT, @@AUTOCOMMIT=0;
LOCK TABLES `inventory_transactions` WRITE;
/*!40000 ALTER TABLE `inventory_transactions` DISABLE KEYS */;
INSERT INTO `inventory_transactions` VALUES
(1,2,-1.00,'SALE',5,'2026-12-04 02:33:13'),
(2,2,-1.00,'SALE',4,'2026-12-04 02:33:13'),
(3,2,-1.00,'SALE',3,'2026-12-04 02:33:13'),
(4,2,-1.00,'SALE',2,'2026-12-04 02:33:13'),
(5,2,-1.00,'SALE',6,'2026-12-04 02:33:45'),
(6,2,-1.00,'SALE',7,'2026-12-04 03:32:11'),
(9,2,-1.00,'SALE',10,'2026-12-04 11:07:51'),
(10,2,-1.00,'SALE',11,'2026-12-04 11:07:51'),
(11,2,-2.00,'SALE',12,'2026-12-04 11:07:51'),
(12,2,-1.00,'SALE',13,'2026-12-04 16:03:07'),
(13,2,-1.00,'SALE',14,'2026-12-04 16:20:47'),
(14,2,-1.00,'SALE',15,'2026-12-04 16:20:47'),
(15,2,-2.00,'SALE',16,'2026-12-04 16:23:03'),
(16,2,-2.00,'SALE',19,'2026-12-04 17:04:47'),
(17,2,-1.00,'SALE',17,'2026-12-04 17:04:55'),
(18,2,-2.00,'SALE',18,'2026-12-04 17:04:55'),
(19,2,-1.00,'SALE',22,'2026-12-05 13:20:03'),
(20,2,-1.00,'SALE',21,'2026-12-05 13:20:12'),
(21,2,-1.00,'SALE',20,'2026-12-05 13:20:21');
/*!40000 ALTER TABLE `inventory_transactions` ENABLE KEYS */;
UNLOCK TABLES;
COMMIT;
SET AUTOCOMMIT=@OLD_AUTOCOMMIT;

--
-- Table structure for table `item_notes`
--

DROP TABLE IF EXISTS `item_notes`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8mb4 */;
CREATE TABLE `item_notes` (
  `note_id` bigint NOT NULL AUTO_INCREMENT,
  `content` varchar(200) NOT NULL,
  PRIMARY KEY (`note_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `item_notes`
--

SET @OLD_AUTOCOMMIT=@@AUTOCOMMIT, @@AUTOCOMMIT=0;
LOCK TABLES `item_notes` WRITE;
/*!40000 ALTER TABLE `item_notes` DISABLE KEYS */;
/*!40000 ALTER TABLE `item_notes` ENABLE KEYS */;
UNLOCK TABLES;
COMMIT;
SET AUTOCOMMIT=@OLD_AUTOCOMMIT;

--
-- Table structure for table `order_item_voids`
--

DROP TABLE IF EXISTS `order_item_voids`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8mb4 */;
CREATE TABLE `order_item_voids` (
  `void_id` bigint NOT NULL AUTO_INCREMENT,
  `order_item_id` bigint NOT NULL,
  `reason_id` bigint DEFAULT NULL,
  `quantity` decimal(10,2) NOT NULL,
  `user_id` bigint DEFAULT NULL,
  `created_at` datetime DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (`void_id`),
  KEY `order_item_id` (`order_item_id`),
  KEY `reason_id` (`reason_id`),
  KEY `user_id` (`user_id`),
  CONSTRAINT `order_item_voids_ibfk_1` FOREIGN KEY (`order_item_id`) REFERENCES `order_items` (`order_item_id`),
  CONSTRAINT `order_item_voids_ibfk_2` FOREIGN KEY (`reason_id`) REFERENCES `void_reasons` (`reason_id`),
  CONSTRAINT `order_item_voids_ibfk_3` FOREIGN KEY (`user_id`) REFERENCES `users` (`user_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `order_item_voids`
--

SET @OLD_AUTOCOMMIT=@@AUTOCOMMIT, @@AUTOCOMMIT=0;
LOCK TABLES `order_item_voids` WRITE;
/*!40000 ALTER TABLE `order_item_voids` DISABLE KEYS */;
/*!40000 ALTER TABLE `order_item_voids` ENABLE KEYS */;
UNLOCK TABLES;
COMMIT;
SET AUTOCOMMIT=@OLD_AUTOCOMMIT;

--
-- Table structure for table `order_items`
--

DROP TABLE IF EXISTS `order_items`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8mb4 */;
CREATE TABLE `order_items` (
  `order_item_id` bigint NOT NULL AUTO_INCREMENT,
  `order_id` bigint NOT NULL,
  `product_id` bigint NOT NULL,
  `product_name` varchar(200) NOT NULL,
  `quantity` decimal(10,2) NOT NULL DEFAULT '1.00',
  `unit_price` decimal(15,2) NOT NULL,
  `tax_percent` decimal(5,2) DEFAULT '0.00',
  `discount_amount` decimal(15,2) DEFAULT '0.00',
  `total_price` decimal(15,2) NOT NULL,
  `status` enum('NEW','PREPARING','SERVED','CANCELLED') DEFAULT 'NEW',
  `note` text,
  PRIMARY KEY (`order_item_id`),
  KEY `order_id` (`order_id`),
  KEY `product_id` (`product_id`),
  CONSTRAINT `order_items_ibfk_1` FOREIGN KEY (`order_id`) REFERENCES `orders` (`order_id`) ON DELETE CASCADE,
  CONSTRAINT `order_items_ibfk_2` FOREIGN KEY (`product_id`) REFERENCES `products` (`product_id`)
) ENGINE=InnoDB AUTO_INCREMENT=23 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `order_items`
--

SET @OLD_AUTOCOMMIT=@@AUTOCOMMIT, @@AUTOCOMMIT=0;
LOCK TABLES `order_items` WRITE;
/*!40000 ALTER TABLE `order_items` DISABLE KEYS */;
INSERT INTO `order_items` VALUES
(2,2,2,'Táo đỏ',1.00,10000.00,8.00,0.00,10800.00,'SERVED',NULL),
(3,3,2,'Táo đỏ',1.00,10000.00,8.00,0.00,10800.00,'SERVED',NULL),
(4,4,2,'Táo đỏ',1.00,10000.00,8.00,0.00,10800.00,'SERVED',NULL),
(5,5,2,'Táo đỏ',1.00,10000.00,8.00,0.00,10800.00,'SERVED',NULL),
(6,6,2,'Táo đỏ',1.00,10000.00,8.00,0.00,10800.00,'SERVED',NULL),
(7,7,2,'Táo đỏ',1.00,10000.00,8.00,0.00,10800.00,'SERVED',NULL),
(10,10,2,'Táo đỏ',1.00,10000.00,8.00,0.00,10800.00,'SERVED',NULL),
(11,11,2,'Táo đỏ',1.00,10000.00,8.00,0.00,10800.00,'SERVED',NULL),
(12,12,2,'Táo đỏ',2.00,10000.00,8.00,0.00,21600.00,'SERVED',NULL),
(13,13,2,'Táo đỏ',1.00,10000.00,8.00,0.00,10800.00,'SERVED',NULL),
(14,14,2,'Táo đỏ',1.00,10000.00,8.00,0.00,10800.00,'SERVED',NULL),
(15,15,2,'Táo đỏ',1.00,10000.00,8.00,0.00,10800.00,'SERVED',NULL),
(16,16,2,'Táo đỏ',2.00,10000.00,8.00,0.00,21600.00,'SERVED',NULL),
(17,17,2,'Táo đỏ',1.00,10000.00,8.00,0.00,10800.00,'SERVED',NULL),
(18,18,2,'Táo đỏ',2.00,10000.00,8.00,0.00,21600.00,'SERVED',NULL),
(19,19,2,'Táo đỏ',2.00,10000.00,8.00,0.00,21600.00,'SERVED',NULL),
(20,20,2,'Táo đỏ',1.00,10000.00,8.00,0.00,10800.00,'SERVED',NULL),
(21,21,2,'Táo đỏ',1.00,10000.00,8.00,0.00,10800.00,'SERVED',NULL),
(22,22,2,'Táo đỏ',1.00,10000.00,8.00,0.00,10800.00,'SERVED',NULL);
/*!40000 ALTER TABLE `order_items` ENABLE KEYS */;
UNLOCK TABLES;
COMMIT;
SET AUTOCOMMIT=@OLD_AUTOCOMMIT;

--
-- Table structure for table `orders`
--

DROP TABLE IF EXISTS `orders`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8mb4 */;
CREATE TABLE `orders` (
  `order_id` bigint NOT NULL AUTO_INCREMENT,
  `order_code` varchar(50) NOT NULL,
  `table_id` bigint DEFAULT NULL,
  `customer_id` bigint DEFAULT NULL,
  `cashier_id` bigint NOT NULL,
  `subtotal` decimal(15,2) DEFAULT '0.00',
  `tax_amount` decimal(15,2) DEFAULT '0.00',
  `discount_amount` decimal(15,2) DEFAULT '0.00',
  `total_amount` decimal(15,2) DEFAULT '0.00',
  `status` enum('OPEN','CONFIRMED','PREPARING','SERVED','COMPLETED','CANCELLED') DEFAULT 'OPEN',
  `note` text,
  `created_at` datetime DEFAULT CURRENT_TIMESTAMP,
  `completed_at` datetime DEFAULT NULL,
  `client_token` varchar(100) DEFAULT NULL,
  PRIMARY KEY (`order_id`),
  UNIQUE KEY `order_code` (`order_code`),
  KEY `created_at` (`created_at`),
  KEY `status` (`status`),
  KEY `table_id` (`table_id`),
  KEY `customer_id` (`customer_id`),
  KEY `cashier_id` (`cashier_id`),
  CONSTRAINT `orders_ibfk_1` FOREIGN KEY (`table_id`) REFERENCES `dining_tables` (`table_id`),
  CONSTRAINT `orders_ibfk_2` FOREIGN KEY (`customer_id`) REFERENCES `customers` (`customer_id`),
  CONSTRAINT `orders_ibfk_3` FOREIGN KEY (`cashier_id`) REFERENCES `users` (`user_id`)
) ENGINE=InnoDB AUTO_INCREMENT=23 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `orders`
--

SET @OLD_AUTOCOMMIT=@@AUTOCOMMIT, @@AUTOCOMMIT=0;
LOCK TABLES `orders` WRITE;
/*!40000 ALTER TABLE `orders` DISABLE KEYS */;
INSERT INTO `orders` VALUES
(2,'KH-0002',2,NULL,1,10000.00,800.00,0.00,10800.00,'COMPLETED','[KHÁCH TẠI BÀN]','2026-12-03 08:50:29','2026-12-04 02:33:13',NULL),
(3,'KH-0003',2,NULL,1,10000.00,800.00,0.00,10800.00,'COMPLETED','[KHÁCH TẠI BÀN]','2026-12-03 09:00:56','2026-12-04 02:33:13',NULL),
(4,'KH-0004',2,NULL,1,10000.00,800.00,0.00,10800.00,'COMPLETED','[KHÁCH TẠI BÀN] | Khách tự đặt qua mobile','2026-12-04 01:46:15','2026-12-04 02:33:13',NULL),
(5,'KH-0005',2,NULL,1,10000.00,800.00,0.00,10800.00,'COMPLETED','[KHÁCH TẠI BÀN] | Khách tự đặt qua mobile','2026-12-04 01:46:17','2026-12-04 02:33:13',NULL),
(6,'KH-0006',2,NULL,1,10000.00,800.00,0.00,10800.00,'COMPLETED','[KHÁCH TẠI BÀN]','2026-12-04 02:33:31','2026-12-04 02:33:45',NULL),
(7,'KH-0007',2,NULL,1,10000.00,800.00,0.00,10800.00,'COMPLETED','[KHÁCH TẠI BÀN]','2026-12-04 03:29:12','2026-12-04 03:32:11',NULL),
(10,'KH-0010',2,NULL,1,10000.00,800.00,0.00,10800.00,'COMPLETED','[KHÁCH TẠI BÀN]','2026-12-04 10:47:29','2026-12-04 11:07:51',NULL),
(11,'KH-0011',2,NULL,1,10000.00,800.00,0.00,10800.00,'COMPLETED','[KHÁCH TẠI BÀN]','2026-12-04 11:00:53','2026-12-04 11:07:51',NULL),
(12,'KH-0012',2,NULL,1,20000.00,1600.00,0.00,21600.00,'COMPLETED','[KHÁCH TẠI BÀN] | Nhân viên tạo đơn tại POS','2026-12-04 11:01:58','2026-12-04 11:07:51',NULL),
(13,'KH-0013',2,NULL,2,10000.00,800.00,0.00,10800.00,'COMPLETED','[KHÁCH TẠI BÀN]','2026-12-04 16:02:25','2026-12-04 16:03:07',NULL),
(14,'KH-0014',2,NULL,2,10000.00,800.00,0.00,10800.00,'COMPLETED','[KHÁCH TẠI BÀN]','2026-12-04 16:06:51','2026-12-04 16:20:47',NULL),
(15,'KH-0015',2,NULL,2,10000.00,800.00,0.00,10800.00,'COMPLETED','[KHÁCH TẠI BÀN]','2026-12-04 16:07:06','2026-12-04 16:20:47',NULL),
(16,'KH-0016',2,NULL,1,20000.00,1600.00,0.00,21600.00,'COMPLETED','[KHÁCH TẠI BÀN]','2026-12-04 16:22:39','2026-12-04 16:23:03',NULL),
(17,'KH-1336',5,NULL,1,10000.00,800.00,0.00,10800.00,'COMPLETED','[KHÁCH TẠI BÀN]','2026-12-04 16:59:20','2026-12-04 17:04:55',NULL),
(18,'POS-3534',5,NULL,1,20000.00,1600.00,0.00,21600.00,'COMPLETED','Nhân viên gọi thêm món tại POS','2026-12-04 17:03:31','2026-12-04 17:04:55',NULL),
(19,'POS-6882',4,NULL,1,20000.00,1600.00,0.00,21600.00,'COMPLETED','Nhân viên gọi thêm món tại POS','2026-12-04 17:04:28','2026-12-04 17:04:47',NULL),
(20,'KH-5823',2,NULL,1,10000.00,800.00,0.00,10800.00,'COMPLETED','[KHÁCH TẠI BÀN]','2026-12-04 17:18:11','2026-12-05 13:20:21',NULL),
(21,'KH-9298',4,NULL,1,10000.00,800.00,0.00,10800.00,'COMPLETED','[KHÁCH TẠI BÀN]','2026-12-04 17:23:33','2026-12-05 13:20:12',NULL),
(22,'KH-5884',5,NULL,1,10000.00,800.00,0.00,10800.00,'COMPLETED','[KHÁCH TẠI BÀN]','2026-12-04 17:40:19','2026-12-05 13:20:03','ct_1796380818986_192212');
/*!40000 ALTER TABLE `orders` ENABLE KEYS */;
UNLOCK TABLES;
COMMIT;
SET AUTOCOMMIT=@OLD_AUTOCOMMIT;

--
-- Table structure for table `payment_methods`
--

DROP TABLE IF EXISTS `payment_methods`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8mb4 */;
CREATE TABLE `payment_methods` (
  `method_id` bigint NOT NULL AUTO_INCREMENT,
  `method_name` varchar(100) NOT NULL,
  `is_active` tinyint(1) DEFAULT '1',
  PRIMARY KEY (`method_id`)
) ENGINE=InnoDB AUTO_INCREMENT=5 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `payment_methods`
--

SET @OLD_AUTOCOMMIT=@@AUTOCOMMIT, @@AUTOCOMMIT=0;
LOCK TABLES `payment_methods` WRITE;
/*!40000 ALTER TABLE `payment_methods` DISABLE KEYS */;
INSERT INTO `payment_methods` VALUES
(1,'Tiền mặt',1),
(2,'Thẻ',1),
(3,'Chuyển khoản',1),
(4,'MoMo',1);
/*!40000 ALTER TABLE `payment_methods` ENABLE KEYS */;
UNLOCK TABLES;
COMMIT;
SET AUTOCOMMIT=@OLD_AUTOCOMMIT;

--
-- Table structure for table `payments`
--

DROP TABLE IF EXISTS `payments`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8mb4 */;
CREATE TABLE `payments` (
  `payment_id` bigint NOT NULL AUTO_INCREMENT,
  `order_id` bigint NOT NULL,
  `method_id` bigint NOT NULL,
  `amount` decimal(15,2) NOT NULL,
  `status` enum('PENDING','SUCCESS','FAILED','REFUNDED') DEFAULT 'PENDING',
  `transaction_code` varchar(150) DEFAULT NULL,
  `paid_at` datetime DEFAULT NULL,
  `created_at` datetime DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (`payment_id`),
  KEY `order_id` (`order_id`),
  KEY `method_id` (`method_id`),
  CONSTRAINT `payments_ibfk_1` FOREIGN KEY (`order_id`) REFERENCES `orders` (`order_id`),
  CONSTRAINT `payments_ibfk_2` FOREIGN KEY (`method_id`) REFERENCES `payment_methods` (`method_id`)
) ENGINE=InnoDB AUTO_INCREMENT=22 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `payments`
--

SET @OLD_AUTOCOMMIT=@@AUTOCOMMIT, @@AUTOCOMMIT=0;
LOCK TABLES `payments` WRITE;
/*!40000 ALTER TABLE `payments` DISABLE KEYS */;
INSERT INTO `payments` VALUES
(1,5,1,10800.00,'SUCCESS',NULL,'2026-12-04 02:33:13','2026-12-04 02:33:13'),
(2,4,1,10800.00,'SUCCESS',NULL,'2026-12-04 02:33:13','2026-12-04 02:33:13'),
(3,3,1,10800.00,'SUCCESS',NULL,'2026-12-04 02:33:13','2026-12-04 02:33:13'),
(4,2,1,10800.00,'SUCCESS',NULL,'2026-12-04 02:33:13','2026-12-04 02:33:13'),
(5,6,1,10800.00,'SUCCESS',NULL,'2026-12-04 02:33:45','2026-12-04 02:33:45'),
(6,7,1,10800.00,'SUCCESS',NULL,'2026-12-04 03:32:11','2026-12-04 03:32:11'),
(9,10,4,10800.00,'SUCCESS',NULL,'2026-12-04 11:07:51','2026-12-04 11:07:51'),
(10,11,4,10800.00,'SUCCESS',NULL,'2026-12-04 11:07:51','2026-12-04 11:07:51'),
(11,12,4,21600.00,'SUCCESS',NULL,'2026-12-04 11:07:51','2026-12-04 11:07:51'),
(12,13,1,10800.00,'SUCCESS',NULL,'2026-12-04 16:03:07','2026-12-04 16:03:07'),
(13,14,4,10800.00,'SUCCESS',NULL,'2026-12-04 16:20:47','2026-12-04 16:20:47'),
(14,15,4,10800.00,'SUCCESS',NULL,'2026-12-04 16:20:47','2026-12-04 16:20:47'),
(15,16,1,21600.00,'SUCCESS',NULL,'2026-12-04 16:23:03','2026-12-04 16:23:03'),
(16,19,1,21600.00,'SUCCESS',NULL,'2026-12-04 17:04:47','2026-12-04 17:04:47'),
(17,17,2,10800.00,'SUCCESS',NULL,'2026-12-04 17:04:55','2026-12-04 17:04:55'),
(18,18,2,21600.00,'SUCCESS',NULL,'2026-12-04 17:04:55','2026-12-04 17:04:55'),
(19,22,1,10800.00,'SUCCESS',NULL,'2026-12-05 13:20:03','2026-12-05 13:20:03'),
(20,21,1,10800.00,'SUCCESS',NULL,'2026-12-05 13:20:12','2026-12-05 13:20:12'),
(21,20,1,10800.00,'SUCCESS',NULL,'2026-12-05 13:20:21','2026-12-05 13:20:21');
/*!40000 ALTER TABLE `payments` ENABLE KEYS */;
UNLOCK TABLES;
COMMIT;
SET AUTOCOMMIT=@OLD_AUTOCOMMIT;

--
-- Table structure for table `permissions`
--

DROP TABLE IF EXISTS `permissions`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8mb4 */;
CREATE TABLE `permissions` (
  `permission_id` bigint NOT NULL AUTO_INCREMENT,
  `permission_code` varchar(100) NOT NULL,
  `permission_name` varchar(150) NOT NULL,
  PRIMARY KEY (`permission_id`),
  UNIQUE KEY `permission_code` (`permission_code`)
) ENGINE=InnoDB AUTO_INCREMENT=624 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `permissions`
--

SET @OLD_AUTOCOMMIT=@@AUTOCOMMIT, @@AUTOCOMMIT=0;
LOCK TABLES `permissions` WRITE;
/*!40000 ALTER TABLE `permissions` DISABLE KEYS */;
INSERT INTO `permissions` VALUES
(1,'dashboard.read','Xem tổng quan'),
(2,'products.read','Xem mặt hàng'),
(3,'products.write','Sửa mặt hàng'),
(4,'categories.read','Xem nhóm hàng'),
(5,'categories.write','Sửa nhóm hàng'),
(6,'tax-rates.read','Xem thuế'),
(7,'tax-rates.write','Sửa thuế'),
(8,'spices.read','Xem gia vị'),
(9,'spices.write','Sửa gia vị'),
(10,'layout.read','Xem màn hình bán'),
(11,'layout.write','Sửa màn hình bán'),
(12,'happy-hours.read','Xem giờ vàng'),
(13,'happy-hours.write','Sửa giờ vàng'),
(14,'item-notes.read','Xem ghi chú món'),
(15,'item-notes.write','Sửa ghi chú món'),
(16,'areas.read','Xem khu vực'),
(17,'areas.write','Sửa khu vực'),
(18,'tables.read','Xem bàn'),
(19,'tables.write','Sửa bàn'),
(20,'void-reasons.read','Xem lý do xóa trả'),
(21,'void-reasons.write','Sửa lý do xóa trả'),
(22,'orders.read','Xem đơn bán'),
(23,'range.read','Xem tổng kết khoảng'),
(24,'monthly.read','Xem tổng kết tháng'),
(25,'payments.read','Xem thanh toán'),
(26,'devices.read','Xem thiết bị'),
(27,'devices.write','Sửa thiết bị'),
(28,'customers.read','Xem khách hàng'),
(29,'customers.write','Sửa khách hàng'),
(30,'coupons.read','Xem mã giảm giá'),
(31,'coupons.write','Sửa mã giảm giá'),
(175,'payment-methods.read','Xem hình thức thanh toán'),
(176,'payment-methods.write','Sửa hình thức thanh toán'),
(180,'orders.checkout','Thanh toán đơn hàng'),
(190,'settings.read','Xem cấu hình cửa hàng'),
(191,'settings.write','Sửa cấu hình cửa hàng');
/*!40000 ALTER TABLE `permissions` ENABLE KEYS */;
UNLOCK TABLES;
COMMIT;
SET AUTOCOMMIT=@OLD_AUTOCOMMIT;

--
-- Table structure for table `product_images`
--

DROP TABLE IF EXISTS `product_images`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8mb4 */;
CREATE TABLE `product_images` (
  `image_id` bigint NOT NULL AUTO_INCREMENT,
  `product_id` bigint NOT NULL,
  `url` varchar(500) NOT NULL,
  `sort_order` int DEFAULT '0',
  PRIMARY KEY (`image_id`),
  KEY `product_id` (`product_id`),
  CONSTRAINT `product_images_ibfk_1` FOREIGN KEY (`product_id`) REFERENCES `products` (`product_id`) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `product_images`
--

SET @OLD_AUTOCOMMIT=@@AUTOCOMMIT, @@AUTOCOMMIT=0;
LOCK TABLES `product_images` WRITE;
/*!40000 ALTER TABLE `product_images` DISABLE KEYS */;
/*!40000 ALTER TABLE `product_images` ENABLE KEYS */;
UNLOCK TABLES;
COMMIT;
SET AUTOCOMMIT=@OLD_AUTOCOMMIT;

--
-- Table structure for table `product_spices`
--

DROP TABLE IF EXISTS `product_spices`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8mb4 */;
CREATE TABLE `product_spices` (
  `product_id` bigint NOT NULL,
  `spice_id` bigint NOT NULL,
  PRIMARY KEY (`product_id`,`spice_id`),
  KEY `spice_id` (`spice_id`),
  CONSTRAINT `product_spices_ibfk_1` FOREIGN KEY (`product_id`) REFERENCES `products` (`product_id`) ON DELETE CASCADE,
  CONSTRAINT `product_spices_ibfk_2` FOREIGN KEY (`spice_id`) REFERENCES `spices` (`spice_id`) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `product_spices`
--

SET @OLD_AUTOCOMMIT=@@AUTOCOMMIT, @@AUTOCOMMIT=0;
LOCK TABLES `product_spices` WRITE;
/*!40000 ALTER TABLE `product_spices` DISABLE KEYS */;
/*!40000 ALTER TABLE `product_spices` ENABLE KEYS */;
UNLOCK TABLES;
COMMIT;
SET AUTOCOMMIT=@OLD_AUTOCOMMIT;

--
-- Table structure for table `products`
--

DROP TABLE IF EXISTS `products`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8mb4 */;
CREATE TABLE `products` (
  `product_id` bigint NOT NULL AUTO_INCREMENT,
  `category_id` bigint NOT NULL,
  `product_name` varchar(200) NOT NULL,
  `product_code` varchar(50) DEFAULT NULL,
  `description` text,
  `price` decimal(15,2) NOT NULL DEFAULT '0.00',
  `cost_price` decimal(15,2) DEFAULT '0.00',
  `stock_quantity` decimal(12,2) DEFAULT '0.00',
  `low_stock_threshold` decimal(12,2) DEFAULT '0.00',
  `image_url` varchar(500) DEFAULT NULL,
  `is_available` tinyint(1) DEFAULT '1',
  `created_at` datetime DEFAULT CURRENT_TIMESTAMP,
  `updated_at` datetime DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  PRIMARY KEY (`product_id`),
  UNIQUE KEY `product_code` (`product_code`),
  KEY `category_id` (`category_id`),
  CONSTRAINT `products_ibfk_1` FOREIGN KEY (`category_id`) REFERENCES `categories` (`category_id`)
) ENGINE=InnoDB AUTO_INCREMENT=4 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `products`
--

SET @OLD_AUTOCOMMIT=@@AUTOCOMMIT, @@AUTOCOMMIT=0;
LOCK TABLES `products` WRITE;
/*!40000 ALTER TABLE `products` DISABLE KEYS */;
INSERT INTO `products` VALUES
(2,2,'Táo đỏ',NULL,NULL,10000.00,9000.00,0.00,0.00,'https://images.unsplash.com/photo-1560806887-1e4cd0b6cbd6?auto=format&fit=crop&w=600&q=80',1,'2026-12-03 08:44:43','2026-12-05 13:20:12');
/*!40000 ALTER TABLE `products` ENABLE KEYS */;
UNLOCK TABLES;
COMMIT;
SET AUTOCOMMIT=@OLD_AUTOCOMMIT;

--
-- Table structure for table `refunds`
--

DROP TABLE IF EXISTS `refunds`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8mb4 */;
CREATE TABLE `refunds` (
  `refund_id` bigint NOT NULL AUTO_INCREMENT,
  `payment_id` bigint NOT NULL,
  `amount` decimal(15,2) NOT NULL,
  `reason_id` bigint DEFAULT NULL,
  `user_id` bigint DEFAULT NULL,
  `created_at` datetime DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (`refund_id`),
  KEY `payment_id` (`payment_id`),
  KEY `reason_id` (`reason_id`),
  KEY `user_id` (`user_id`),
  CONSTRAINT `refunds_ibfk_1` FOREIGN KEY (`payment_id`) REFERENCES `payments` (`payment_id`),
  CONSTRAINT `refunds_ibfk_2` FOREIGN KEY (`reason_id`) REFERENCES `void_reasons` (`reason_id`),
  CONSTRAINT `refunds_ibfk_3` FOREIGN KEY (`user_id`) REFERENCES `users` (`user_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `refunds`
--

SET @OLD_AUTOCOMMIT=@@AUTOCOMMIT, @@AUTOCOMMIT=0;
LOCK TABLES `refunds` WRITE;
/*!40000 ALTER TABLE `refunds` DISABLE KEYS */;
/*!40000 ALTER TABLE `refunds` ENABLE KEYS */;
UNLOCK TABLES;
COMMIT;
SET AUTOCOMMIT=@OLD_AUTOCOMMIT;

--
-- Table structure for table `role_permissions`
--

DROP TABLE IF EXISTS `role_permissions`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8mb4 */;
CREATE TABLE `role_permissions` (
  `role_id` bigint NOT NULL,
  `permission_id` bigint NOT NULL,
  PRIMARY KEY (`role_id`,`permission_id`),
  KEY `permission_id` (`permission_id`),
  CONSTRAINT `role_permissions_ibfk_1` FOREIGN KEY (`role_id`) REFERENCES `roles` (`role_id`) ON DELETE CASCADE,
  CONSTRAINT `role_permissions_ibfk_2` FOREIGN KEY (`permission_id`) REFERENCES `permissions` (`permission_id`) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `role_permissions`
--

SET @OLD_AUTOCOMMIT=@@AUTOCOMMIT, @@AUTOCOMMIT=0;
LOCK TABLES `role_permissions` WRITE;
/*!40000 ALTER TABLE `role_permissions` DISABLE KEYS */;
INSERT INTO `role_permissions` VALUES
(3,1),
(3,2),
(3,4),
(3,8),
(3,10),
(3,12),
(3,14),
(3,16),
(3,18),
(3,19),
(3,22),
(3,25),
(3,28),
(3,29),
(3,175),
(3,180);
/*!40000 ALTER TABLE `role_permissions` ENABLE KEYS */;
UNLOCK TABLES;
COMMIT;
SET AUTOCOMMIT=@OLD_AUTOCOMMIT;

--
-- Table structure for table `roles`
--

DROP TABLE IF EXISTS `roles`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8mb4 */;
CREATE TABLE `roles` (
  `role_id` bigint NOT NULL AUTO_INCREMENT,
  `role_name` varchar(50) NOT NULL,
  `description` varchar(255) DEFAULT NULL,
  PRIMARY KEY (`role_id`),
  UNIQUE KEY `role_name` (`role_name`)
) ENGINE=InnoDB AUTO_INCREMENT=55 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `roles`
--

SET @OLD_AUTOCOMMIT=@@AUTOCOMMIT, @@AUTOCOMMIT=0;
LOCK TABLES `roles` WRITE;
/*!40000 ALTER TABLE `roles` DISABLE KEYS */;
INSERT INTO `roles` VALUES
(1,'ADMIN',NULL),
(2,'MANAGER',NULL),
(3,'CASHIER',NULL);
/*!40000 ALTER TABLE `roles` ENABLE KEYS */;
UNLOCK TABLES;
COMMIT;
SET AUTOCOMMIT=@OLD_AUTOCOMMIT;

--
-- Table structure for table `sale_screen_layout`
--

DROP TABLE IF EXISTS `sale_screen_layout`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8mb4 */;
CREATE TABLE `sale_screen_layout` (
  `layout_id` bigint NOT NULL AUTO_INCREMENT,
  `product_id` bigint NOT NULL,
  `page_no` int DEFAULT '1',
  `position` int DEFAULT '0',
  `color` varchar(10) DEFAULT NULL,
  PRIMARY KEY (`layout_id`),
  UNIQUE KEY `page_no` (`page_no`,`position`),
  KEY `product_id` (`product_id`),
  CONSTRAINT `sale_screen_layout_ibfk_1` FOREIGN KEY (`product_id`) REFERENCES `products` (`product_id`) ON DELETE CASCADE
) ENGINE=InnoDB AUTO_INCREMENT=2 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `sale_screen_layout`
--

SET @OLD_AUTOCOMMIT=@@AUTOCOMMIT, @@AUTOCOMMIT=0;
LOCK TABLES `sale_screen_layout` WRITE;
/*!40000 ALTER TABLE `sale_screen_layout` DISABLE KEYS */;
INSERT INTO `sale_screen_layout` VALUES
(1,2,1,1,'purple');
/*!40000 ALTER TABLE `sale_screen_layout` ENABLE KEYS */;
UNLOCK TABLES;
COMMIT;
SET AUTOCOMMIT=@OLD_AUTOCOMMIT;

--
-- Table structure for table `schema_versions`
--

DROP TABLE IF EXISTS `schema_versions`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8mb4 */;
CREATE TABLE `schema_versions` (
  `version` int NOT NULL,
  PRIMARY KEY (`version`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `schema_versions`
--

SET @OLD_AUTOCOMMIT=@@AUTOCOMMIT, @@AUTOCOMMIT=0;
LOCK TABLES `schema_versions` WRITE;
/*!40000 ALTER TABLE `schema_versions` DISABLE KEYS */;
/*!40000 ALTER TABLE `schema_versions` ENABLE KEYS */;
UNLOCK TABLES;
COMMIT;
SET AUTOCOMMIT=@OLD_AUTOCOMMIT;

--
-- Table structure for table `spices`
--

DROP TABLE IF EXISTS `spices`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8mb4 */;
CREATE TABLE `spices` (
  `spice_id` bigint NOT NULL AUTO_INCREMENT,
  `spice_name` varchar(100) NOT NULL,
  `extra_price` decimal(15,2) DEFAULT '0.00',
  `is_active` tinyint(1) DEFAULT '1',
  PRIMARY KEY (`spice_id`)
) ENGINE=InnoDB AUTO_INCREMENT=2 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `spices`
--

SET @OLD_AUTOCOMMIT=@@AUTOCOMMIT, @@AUTOCOMMIT=0;
LOCK TABLES `spices` WRITE;
/*!40000 ALTER TABLE `spices` DISABLE KEYS */;
INSERT INTO `spices` VALUES
(1,'đường',0.00,1);
/*!40000 ALTER TABLE `spices` ENABLE KEYS */;
UNLOCK TABLES;
COMMIT;
SET AUTOCOMMIT=@OLD_AUTOCOMMIT;

--
-- Table structure for table `store_settings`
--

DROP TABLE IF EXISTS `store_settings`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8mb4 */;
CREATE TABLE `store_settings` (
  `setting_id` bigint NOT NULL AUTO_INCREMENT,
  `setting_key` varchar(100) NOT NULL,
  `setting_value` text,
  `updated_at` datetime DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  PRIMARY KEY (`setting_id`),
  UNIQUE KEY `setting_key` (`setting_key`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `store_settings`
--

SET @OLD_AUTOCOMMIT=@@AUTOCOMMIT, @@AUTOCOMMIT=0;
LOCK TABLES `store_settings` WRITE;
/*!40000 ALTER TABLE `store_settings` DISABLE KEYS */;
/*!40000 ALTER TABLE `store_settings` ENABLE KEYS */;
UNLOCK TABLES;
COMMIT;
SET AUTOCOMMIT=@OLD_AUTOCOMMIT;

--
-- Table structure for table `table_areas`
--

DROP TABLE IF EXISTS `table_areas`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8mb4 */;
CREATE TABLE `table_areas` (
  `area_id` bigint NOT NULL AUTO_INCREMENT,
  `area_name` varchar(100) NOT NULL,
  `description` varchar(255) DEFAULT NULL,
  PRIMARY KEY (`area_id`)
) ENGINE=InnoDB AUTO_INCREMENT=6 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `table_areas`
--

SET @OLD_AUTOCOMMIT=@@AUTOCOMMIT, @@AUTOCOMMIT=0;
LOCK TABLES `table_areas` WRITE;
/*!40000 ALTER TABLE `table_areas` DISABLE KEYS */;
INSERT INTO `table_areas` VALUES
(2,'Bên ngoài',NULL),
(3,'bên trong',NULL),
(4,'trên lầu',NULL);
/*!40000 ALTER TABLE `table_areas` ENABLE KEYS */;
UNLOCK TABLES;
COMMIT;
SET AUTOCOMMIT=@OLD_AUTOCOMMIT;

--
-- Table structure for table `tax_rates`
--

DROP TABLE IF EXISTS `tax_rates`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8mb4 */;
CREATE TABLE `tax_rates` (
  `tax_rate_id` bigint NOT NULL AUTO_INCREMENT,
  `tax_name` varchar(100) NOT NULL,
  `tax_percent` decimal(5,2) NOT NULL DEFAULT '0.00',
  `is_active` tinyint(1) DEFAULT '1',
  PRIMARY KEY (`tax_rate_id`)
) ENGINE=InnoDB AUTO_INCREMENT=5 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `tax_rates`
--

SET @OLD_AUTOCOMMIT=@@AUTOCOMMIT, @@AUTOCOMMIT=0;
LOCK TABLES `tax_rates` WRITE;
/*!40000 ALTER TABLE `tax_rates` DISABLE KEYS */;
INSERT INTO `tax_rates` VALUES
(1,'VAT 0%',0.00,1),
(2,'VAT 8%',8.00,1),
(3,'VAT 10%',10.00,1);
/*!40000 ALTER TABLE `tax_rates` ENABLE KEYS */;
UNLOCK TABLES;
COMMIT;
SET AUTOCOMMIT=@OLD_AUTOCOMMIT;

--
-- Table structure for table `user_roles`
--

DROP TABLE IF EXISTS `user_roles`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8mb4 */;
CREATE TABLE `user_roles` (
  `user_id` bigint NOT NULL,
  `role_id` bigint NOT NULL,
  PRIMARY KEY (`user_id`,`role_id`),
  KEY `role_id` (`role_id`),
  CONSTRAINT `user_roles_ibfk_1` FOREIGN KEY (`user_id`) REFERENCES `users` (`user_id`) ON DELETE CASCADE,
  CONSTRAINT `user_roles_ibfk_2` FOREIGN KEY (`role_id`) REFERENCES `roles` (`role_id`) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `user_roles`
--

SET @OLD_AUTOCOMMIT=@@AUTOCOMMIT, @@AUTOCOMMIT=0;
LOCK TABLES `user_roles` WRITE;
/*!40000 ALTER TABLE `user_roles` DISABLE KEYS */;
INSERT INTO `user_roles` VALUES
(1,1),
(2,2);
/*!40000 ALTER TABLE `user_roles` ENABLE KEYS */;
UNLOCK TABLES;
COMMIT;
SET AUTOCOMMIT=@OLD_AUTOCOMMIT;

--
-- Table structure for table `users`
--

DROP TABLE IF EXISTS `users`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8mb4 */;
CREATE TABLE `users` (
  `user_id` bigint NOT NULL AUTO_INCREMENT,
  `full_name` varchar(150) NOT NULL,
  `email` varchar(150) NOT NULL,
  `password_hash` varchar(255) NOT NULL,
  `phone` varchar(20) DEFAULT NULL,
  `is_active` tinyint(1) DEFAULT '1',
  `created_at` datetime DEFAULT CURRENT_TIMESTAMP,
  `updated_at` datetime DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  PRIMARY KEY (`user_id`),
  UNIQUE KEY `email` (`email`)
) ENGINE=InnoDB AUTO_INCREMENT=3 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `users`
--

SET @OLD_AUTOCOMMIT=@@AUTOCOMMIT, @@AUTOCOMMIT=0;
LOCK TABLES `users` WRITE;
/*!40000 ALTER TABLE `users` DISABLE KEYS */;
INSERT INTO `users` VALUES
(1,'Quản trị viên','admin@restaurant.local','$2a$10$.bkNUUYGl.n7MgVpMerAG.V5s/E4MmTqEHdJp0b1lG1idwn4orHXe',NULL,1,'2026-12-03 03:02:33','2026-12-03 03:02:33'),
(2,'huy','quochuyle231@gmail.com','$2a$10$0s7n4Zvt.d.TNTuWQeFfL.M8FS4MWZEz/NNPvDkKzkeGwMQzSy18e',NULL,1,'2026-12-04 12:13:33','2026-12-04 12:13:33');
/*!40000 ALTER TABLE `users` ENABLE KEYS */;
UNLOCK TABLES;
COMMIT;
SET AUTOCOMMIT=@OLD_AUTOCOMMIT;

--
-- Table structure for table `void_reasons`
--

DROP TABLE IF EXISTS `void_reasons`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8mb4 */;
CREATE TABLE `void_reasons` (
  `reason_id` bigint NOT NULL AUTO_INCREMENT,
  `reason_name` varchar(150) NOT NULL,
  `is_active` tinyint(1) DEFAULT '1',
  PRIMARY KEY (`reason_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `void_reasons`
--

SET @OLD_AUTOCOMMIT=@@AUTOCOMMIT, @@AUTOCOMMIT=0;
LOCK TABLES `void_reasons` WRITE;
/*!40000 ALTER TABLE `void_reasons` DISABLE KEYS */;
/*!40000 ALTER TABLE `void_reasons` ENABLE KEYS */;
UNLOCK TABLES;
COMMIT;
SET AUTOCOMMIT=@OLD_AUTOCOMMIT;

--
-- Table structure for table `work_sessions`
--

DROP TABLE IF EXISTS `work_sessions`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8mb4 */;
CREATE TABLE `work_sessions` (
  `session_id` bigint NOT NULL AUTO_INCREMENT,
  `user_id` bigint NOT NULL,
  `opened_at` datetime DEFAULT CURRENT_TIMESTAMP,
  `closed_at` datetime DEFAULT NULL,
  `opening_balance` decimal(15,2) DEFAULT '0.00',
  `actual_closing_balance` decimal(15,2) DEFAULT NULL,
  `expected_closing_balance` decimal(15,2) DEFAULT '0.00',
  `status` enum('OPEN','CLOSED') DEFAULT 'OPEN',
  PRIMARY KEY (`session_id`),
  KEY `user_id` (`user_id`),
  KEY `status` (`status`),
  CONSTRAINT `work_sessions_ibfk_1` FOREIGN KEY (`user_id`) REFERENCES `users` (`user_id`)
) ENGINE=InnoDB AUTO_INCREMENT=2 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `work_sessions`
--

SET @OLD_AUTOCOMMIT=@@AUTOCOMMIT, @@AUTOCOMMIT=0;
LOCK TABLES `work_sessions` WRITE;
/*!40000 ALTER TABLE `work_sessions` DISABLE KEYS */;
/*!40000 ALTER TABLE `work_sessions` ENABLE KEYS */;
UNLOCK TABLES;
COMMIT;
SET AUTOCOMMIT=@OLD_AUTOCOMMIT;
/*!40103 SET TIME_ZONE=@OLD_TIME_ZONE */;

/*!40101 SET SQL_MODE=@OLD_SQL_MODE */;
/*!40014 SET FOREIGN_KEY_CHECKS=@OLD_FOREIGN_KEY_CHECKS */;
/*!40014 SET UNIQUE_CHECKS=@OLD_UNIQUE_CHECKS */;
/*!40101 SET CHARACTER_SET_CLIENT=@OLD_CHARACTER_SET_CLIENT */;
/*!40101 SET CHARACTER_SET_RESULTS=@OLD_CHARACTER_SET_RESULTS */;
/*!40101 SET COLLATION_CONNECTION=@OLD_COLLATION_CONNECTION */;
/*M!100616 SET NOTE_VERBOSITY=@OLD_NOTE_VERBOSITY */;

-- Dump completed on 2026-12-05 13:36:34
