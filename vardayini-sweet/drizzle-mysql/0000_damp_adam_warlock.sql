CREATE TABLE `activity_logs` (
	`id` int AUTO_INCREMENT NOT NULL,
	`user_id` int,
	`user_name` varchar(120),
	`user_email` varchar(160),
	`user_role` varchar(40),
	`action` varchar(80) NOT NULL,
	`module` varchar(80) NOT NULL,
	`record_id` int,
	`previous_value` text,
	`updated_value` text,
	`details` text,
	`ip_address` varchar(60),
	`created_at` timestamp NOT NULL DEFAULT (now()),
	CONSTRAINT `activity_logs_id` PRIMARY KEY(`id`)
);
--> statement-breakpoint
CREATE TABLE `addresses` (
	`id` int AUTO_INCREMENT NOT NULL,
	`user_id` int NOT NULL,
	`label` varchar(40) NOT NULL DEFAULT 'Home',
	`line1` varchar(200) NOT NULL,
	`city` varchar(80) NOT NULL,
	`state` varchar(80) NOT NULL,
	`state_code` varchar(10) NOT NULL DEFAULT '24',
	`pincode` varchar(12) NOT NULL,
	`phone` varchar(20) NOT NULL,
	`gstin` varchar(20),
	`latitude` decimal(10,6),
	`longitude` decimal(10,6),
	`address_type` varchar(20) NOT NULL DEFAULT 'home',
	CONSTRAINT `addresses_id` PRIMARY KEY(`id`)
);
--> statement-breakpoint
CREATE TABLE `admin_notifications` (
	`id` int AUTO_INCREMENT NOT NULL,
	`type` varchar(40) NOT NULL,
	`title` varchar(200) NOT NULL,
	`message` text NOT NULL,
	`data` text,
	`is_read` boolean NOT NULL DEFAULT false,
	`created_at` timestamp NOT NULL DEFAULT (now()),
	CONSTRAINT `admin_notifications_id` PRIMARY KEY(`id`)
);
--> statement-breakpoint
CREATE TABLE `admin_permissions` (
	`id` int AUTO_INCREMENT NOT NULL,
	`user_id` int NOT NULL,
	`permission_slug` varchar(120) NOT NULL,
	`created_at` timestamp NOT NULL DEFAULT (now()),
	CONSTRAINT `admin_permissions_id` PRIMARY KEY(`id`),
	CONSTRAINT `admin_perm_user_slug_idx` UNIQUE(`user_id`,`permission_slug`)
);
--> statement-breakpoint
CREATE TABLE `admin_sessions` (
	`id` int AUTO_INCREMENT NOT NULL,
	`user_id` int NOT NULL,
	`token` varchar(255) NOT NULL,
	`ip_address` varchar(60),
	`user_agent` text,
	`expires_at` timestamp NOT NULL,
	`is_active` boolean NOT NULL DEFAULT true,
	`created_at` timestamp NOT NULL DEFAULT (now()),
	CONSTRAINT `admin_sessions_id` PRIMARY KEY(`id`),
	CONSTRAINT `admin_sessions_token_unique` UNIQUE(`token`)
);
--> statement-breakpoint
CREATE TABLE `approval_requests` (
	`id` int AUTO_INCREMENT NOT NULL,
	`requester_id` int NOT NULL,
	`requester_name` varchar(120) NOT NULL,
	`request_type` varchar(80) NOT NULL,
	`module` varchar(80) NOT NULL,
	`record_id` int,
	`description` text NOT NULL,
	`payload` text,
	`status` varchar(40) NOT NULL DEFAULT 'pending',
	`reviewer_id` int,
	`reviewer_name` varchar(120),
	`review_note` text,
	`reviewed_at` timestamp,
	`created_at` timestamp NOT NULL DEFAULT (now()),
	CONSTRAINT `approval_requests_id` PRIMARY KEY(`id`)
);
--> statement-breakpoint
CREATE TABLE `cart_items` (
	`id` int AUTO_INCREMENT NOT NULL,
	`user_id` int,
	`session_id` varchar(80),
	`variant_id` int NOT NULL,
	`quantity` int NOT NULL DEFAULT 1,
	`created_at` timestamp NOT NULL DEFAULT (now()),
	CONSTRAINT `cart_items_id` PRIMARY KEY(`id`)
);
--> statement-breakpoint
CREATE TABLE `categories` (
	`id` int AUTO_INCREMENT NOT NULL,
	`name` varchar(120) NOT NULL,
	`slug` varchar(140) NOT NULL,
	`description` text NOT NULL,
	`image_url` text NOT NULL,
	`sort_order` int NOT NULL DEFAULT 0,
	CONSTRAINT `categories_id` PRIMARY KEY(`id`),
	CONSTRAINT `categories_slug_unique` UNIQUE(`slug`)
);
--> statement-breakpoint
CREATE TABLE `cms_pages` (
	`id` int AUTO_INCREMENT NOT NULL,
	`title` varchar(200) NOT NULL,
	`slug` varchar(200) NOT NULL,
	`content` text NOT NULL,
	`meta_title` varchar(200),
	`meta_description` text,
	`is_published` boolean NOT NULL DEFAULT true,
	`author_id` int,
	`created_at` timestamp NOT NULL DEFAULT (now()),
	`updated_at` timestamp NOT NULL DEFAULT (now()),
	CONSTRAINT `cms_pages_id` PRIMARY KEY(`id`),
	CONSTRAINT `cms_pages_slug_unique` UNIQUE(`slug`)
);
--> statement-breakpoint
CREATE TABLE `coupons` (
	`id` int AUTO_INCREMENT NOT NULL,
	`code` varchar(40) NOT NULL,
	`description` text NOT NULL,
	`type` varchar(20) NOT NULL,
	`value` int NOT NULL,
	`min_order` int NOT NULL DEFAULT 0,
	`active` boolean NOT NULL DEFAULT true,
	CONSTRAINT `coupons_id` PRIMARY KEY(`id`),
	CONSTRAINT `coupons_code_unique` UNIQUE(`code`)
);
--> statement-breakpoint
CREATE TABLE `customer_notification_reads` (
	`id` int AUTO_INCREMENT NOT NULL,
	`notification_id` int NOT NULL,
	`user_id` int NOT NULL,
	`read_at` timestamp NOT NULL DEFAULT (now()),
	CONSTRAINT `customer_notification_reads_id` PRIMARY KEY(`id`)
);
--> statement-breakpoint
CREATE TABLE `customer_notifications` (
	`id` int AUTO_INCREMENT NOT NULL,
	`user_id` int,
	`type` varchar(50) NOT NULL DEFAULT 'order_update',
	`title` varchar(180) NOT NULL,
	`message` text NOT NULL,
	`order_number` varchar(60),
	`action_url` varchar(255),
	`data` text,
	`is_read` boolean NOT NULL DEFAULT false,
	`created_at` timestamp NOT NULL DEFAULT (now()),
	CONSTRAINT `customer_notifications_id` PRIMARY KEY(`id`)
);
--> statement-breakpoint
CREATE TABLE `email_logs` (
	`id` int AUTO_INCREMENT NOT NULL,
	`order_number` varchar(40),
	`recipient_name` varchar(160) NOT NULL,
	`recipient_email` varchar(160) NOT NULL,
	`subject` varchar(255) NOT NULL,
	`template_name` varchar(80) NOT NULL,
	`status` varchar(40) NOT NULL DEFAULT 'Delivered',
	`created_at` timestamp NOT NULL DEFAULT (now()),
	CONSTRAINT `email_logs_id` PRIMARY KEY(`id`)
);
--> statement-breakpoint
CREATE TABLE `invoice_sequences` (
	`year` int NOT NULL,
	`last_number` int NOT NULL DEFAULT 0,
	CONSTRAINT `invoice_sequences_year` PRIMARY KEY(`year`)
);
--> statement-breakpoint
CREATE TABLE `invoices` (
	`id` int AUTO_INCREMENT NOT NULL,
	`invoice_number` varchar(60) NOT NULL,
	`order_id` int NOT NULL,
	`invoice_date` timestamp NOT NULL DEFAULT (now()),
	`place_of_supply` varchar(80) NOT NULL,
	`is_inter_state` boolean NOT NULL DEFAULT false,
	`seller_snapshot` text NOT NULL,
	`buyer_snapshot` text NOT NULL,
	`items_snapshot` text NOT NULL,
	`taxable_value` decimal(12,2) NOT NULL,
	`cgst` decimal(12,2) NOT NULL DEFAULT '0.00',
	`sgst` decimal(12,2) NOT NULL DEFAULT '0.00',
	`igst` decimal(12,2) NOT NULL DEFAULT '0.00',
	`discount` decimal(12,2) NOT NULL DEFAULT '0.00',
	`delivery_fee` decimal(12,2) NOT NULL DEFAULT '0.00',
	`round_off` decimal(6,2) NOT NULL DEFAULT '0.00',
	`grand_total` decimal(12,2) NOT NULL,
	`total_in_words` text NOT NULL,
	`status` varchar(20) NOT NULL DEFAULT 'issued',
	`pdf_url` text,
	`created_at` timestamp NOT NULL DEFAULT (now()),
	CONSTRAINT `invoices_id` PRIMARY KEY(`id`),
	CONSTRAINT `invoices_invoice_number_unique` UNIQUE(`invoice_number`)
);
--> statement-breakpoint
CREATE TABLE `kitchen_cameras` (
	`id` int AUTO_INCREMENT NOT NULL,
	`name` varchar(120) NOT NULL,
	`stream_url` text NOT NULL,
	`is_public` boolean NOT NULL DEFAULT true,
	`is_active` boolean NOT NULL DEFAULT true,
	`store_id` int,
	`created_at` timestamp NOT NULL DEFAULT (now()),
	CONSTRAINT `kitchen_cameras_id` PRIMARY KEY(`id`)
);
--> statement-breakpoint
CREATE TABLE `kitchen_settings` (
	`id` int AUTO_INCREMENT NOT NULL,
	`mode` varchar(20) NOT NULL DEFAULT 'recorded',
	`homepage_section_enabled` boolean NOT NULL DEFAULT true,
	`working_hours_start` varchar(10) NOT NULL DEFAULT '07:00',
	`working_hours_end` varchar(10) NOT NULL DEFAULT '20:30',
	`retention_days` int NOT NULL DEFAULT 15,
	`require_ready_photo` boolean NOT NULL DEFAULT true,
	`blur_faces_notice` boolean NOT NULL DEFAULT true,
	`updated_at` timestamp NOT NULL DEFAULT (now()),
	CONSTRAINT `kitchen_settings_id` PRIMARY KEY(`id`)
);
--> statement-breakpoint
CREATE TABLE `login_history` (
	`id` int AUTO_INCREMENT NOT NULL,
	`user_id` int,
	`email` varchar(160) NOT NULL,
	`ip_address` varchar(60),
	`user_agent` text,
	`status` varchar(40) NOT NULL DEFAULT 'success',
	`reason` text,
	`created_at` timestamp NOT NULL DEFAULT (now()),
	CONSTRAINT `login_history_id` PRIMARY KEY(`id`)
);
--> statement-breakpoint
CREATE TABLE `order_items` (
	`id` int AUTO_INCREMENT NOT NULL,
	`order_id` int NOT NULL,
	`variant_id` int,
	`product_name` varchar(160) NOT NULL,
	`variant_weight` varchar(40) NOT NULL,
	`unit_price` int NOT NULL,
	`quantity` int NOT NULL,
	`image_url` text NOT NULL,
	`hsn_code` varchar(20) NOT NULL DEFAULT '21069099',
	`tax_rate` int NOT NULL DEFAULT 5,
	`taxable_amount` int NOT NULL DEFAULT 0,
	`cgst_amount` decimal(10,2) NOT NULL DEFAULT '0.00',
	`sgst_amount` decimal(10,2) NOT NULL DEFAULT '0.00',
	`igst_amount` decimal(10,2) NOT NULL DEFAULT '0.00',
	`total_amount` int NOT NULL DEFAULT 0,
	CONSTRAINT `order_items_id` PRIMARY KEY(`id`)
);
--> statement-breakpoint
CREATE TABLE `order_media` (
	`id` int AUTO_INCREMENT NOT NULL,
	`order_id` int NOT NULL,
	`order_number` varchar(40) NOT NULL,
	`stage` varchar(40) NOT NULL,
	`file_url` text NOT NULL,
	`media_type` varchar(20) NOT NULL DEFAULT 'image',
	`size_bytes` int NOT NULL DEFAULT 0,
	`caption` text,
	`uploaded_by` varchar(80) NOT NULL DEFAULT 'Kitchen Staff',
	`hidden` boolean NOT NULL DEFAULT false,
	`delete_after` timestamp,
	`created_at` timestamp NOT NULL DEFAULT (now()),
	CONSTRAINT `order_media_id` PRIMARY KEY(`id`)
);
--> statement-breakpoint
CREATE TABLE `order_status_history` (
	`id` int AUTO_INCREMENT NOT NULL,
	`order_id` int NOT NULL,
	`status` varchar(40) NOT NULL,
	`note` text,
	`location` varchar(120),
	`changed_by` varchar(40) NOT NULL DEFAULT 'system',
	`created_at` timestamp NOT NULL DEFAULT (now()),
	CONSTRAINT `order_status_history_id` PRIMARY KEY(`id`)
);
--> statement-breakpoint
CREATE TABLE `orders` (
	`id` int AUTO_INCREMENT NOT NULL,
	`order_number` varchar(40) NOT NULL,
	`user_id` int,
	`guest_name` varchar(120),
	`guest_phone` varchar(20),
	`session_id` varchar(120),
	`guest_token_hash` text,
	`status` varchar(30) NOT NULL DEFAULT 'pending',
	`subtotal` int NOT NULL,
	`discount` int NOT NULL DEFAULT 0,
	`delivery_fee` int NOT NULL DEFAULT 0,
	`tax` int NOT NULL DEFAULT 0,
	`total` int NOT NULL,
	`coupon_code` varchar(40),
	`address_snapshot` text NOT NULL,
	`delivery_slot` varchar(80) NOT NULL,
	`fulfillment_type` varchar(20) NOT NULL DEFAULT 'delivery',
	`pickup_store_id` int,
	`pickup_date` varchar(30),
	`pickup_slot` varchar(80),
	`estimated_ready_at` timestamp,
	`actual_ready_at` timestamp,
	`pickup_otp` varchar(10),
	`pickup_verified_by` varchar(120),
	`payment_method` varchar(30) NOT NULL,
	`payment_status` varchar(30) NOT NULL DEFAULT 'pending',
	`courier_name` varchar(80),
	`tracking_number` varchar(80),
	`tracking_url` text,
	`expected_delivery_date` timestamp,
	`delivered_at` timestamp,
	`cancelled_at` timestamp,
	`cancel_reason` text,
	`return_reason` text,
	`return_status` varchar(40) NOT NULL DEFAULT 'none',
	`refund_status` varchar(40) NOT NULL DEFAULT 'none',
	`refund_amount` int NOT NULL DEFAULT 0,
	`distance_km` decimal(6,2),
	`assigned_store_id` int,
	`created_at` timestamp NOT NULL DEFAULT (now()),
	CONSTRAINT `orders_id` PRIMARY KEY(`id`),
	CONSTRAINT `orders_order_number_unique` UNIQUE(`order_number`)
);
--> statement-breakpoint
CREATE TABLE `otp_logs` (
	`id` int AUTO_INCREMENT NOT NULL,
	`phone` varchar(30) NOT NULL,
	`otp_code` varchar(10) NOT NULL,
	`purpose` varchar(120) NOT NULL,
	`gateway` varchar(80) NOT NULL DEFAULT 'Fast2SMS DLT',
	`status` varchar(40) NOT NULL DEFAULT 'Verified',
	`created_at` timestamp NOT NULL DEFAULT (now()),
	CONSTRAINT `otp_logs_id` PRIMARY KEY(`id`)
);
--> statement-breakpoint
CREATE TABLE `payments` (
	`id` int AUTO_INCREMENT NOT NULL,
	`order_id` int NOT NULL,
	`user_id` int,
	`payment_method` varchar(50) NOT NULL,
	`transaction_id` varchar(150),
	`amount` decimal(10,2) NOT NULL,
	`payment_status` varchar(30) NOT NULL DEFAULT 'Pending',
	`payment_date` timestamp DEFAULT (now()),
	`currency` varchar(10) NOT NULL DEFAULT 'INR',
	`gateway_response` text,
	`refund_amount` decimal(10,2) DEFAULT '0.00',
	`refund_reason` text,
	`created_at` timestamp NOT NULL DEFAULT (now()),
	`updated_at` timestamp NOT NULL DEFAULT (now()),
	CONSTRAINT `payments_id` PRIMARY KEY(`id`)
);
--> statement-breakpoint
CREATE TABLE `permissions` (
	`id` int AUTO_INCREMENT NOT NULL,
	`name` varchar(120) NOT NULL,
	`slug` varchar(120) NOT NULL,
	`module` varchar(80) NOT NULL,
	`action` varchar(40) NOT NULL DEFAULT 'manage',
	`description` text,
	`created_at` timestamp NOT NULL DEFAULT (now()),
	CONSTRAINT `permissions_id` PRIMARY KEY(`id`),
	CONSTRAINT `permissions_slug_unique` UNIQUE(`slug`)
);
--> statement-breakpoint
CREATE TABLE `product_quiz_tags` (
	`id` int AUTO_INCREMENT NOT NULL,
	`product_id` int NOT NULL,
	`sweetness_level` varchar(20) NOT NULL DEFAULT 'medium',
	`contains_nuts` varchar(20) NOT NULL DEFAULT 'no',
	`mithai_type` varchar(40) NOT NULL DEFAULT 'dry',
	`occasions` text NOT NULL,
	`dietary_tags` text NOT NULL,
	`texture` varchar(40) DEFAULT 'soft_melt',
	`quiz_description` text,
	`is_featured_in_quiz` boolean NOT NULL DEFAULT false,
	`updated_at` timestamp NOT NULL DEFAULT (now()),
	CONSTRAINT `product_quiz_tags_id` PRIMARY KEY(`id`),
	CONSTRAINT `product_quiz_tags_product_id_unique` UNIQUE(`product_id`)
);
--> statement-breakpoint
CREATE TABLE `product_variants` (
	`id` int AUTO_INCREMENT NOT NULL,
	`product_id` int NOT NULL,
	`weight` varchar(40) NOT NULL,
	`sku` varchar(80) NOT NULL,
	`price` int NOT NULL,
	`discounted_price` int,
	`stock` int NOT NULL DEFAULT 0,
	`pack_name` varchar(80) DEFAULT 'Standard Pack',
	`is_default` boolean NOT NULL DEFAULT false,
	`is_active` boolean NOT NULL DEFAULT true,
	CONSTRAINT `product_variants_id` PRIMARY KEY(`id`),
	CONSTRAINT `product_variants_sku_unique` UNIQUE(`sku`)
);
--> statement-breakpoint
CREATE TABLE `products` (
	`id` int AUTO_INCREMENT NOT NULL,
	`category_id` int NOT NULL,
	`name` varchar(160) NOT NULL,
	`slug` varchar(180) NOT NULL,
	`description` text NOT NULL,
	`image_url` text NOT NULL,
	`tags` text NOT NULL,
	`is_featured` boolean NOT NULL DEFAULT false,
	`is_active` boolean NOT NULL DEFAULT true,
	`is_archived` boolean NOT NULL DEFAULT false,
	`created_at` timestamp NOT NULL DEFAULT (now()),
	CONSTRAINT `products_id` PRIMARY KEY(`id`),
	CONSTRAINT `products_slug_unique` UNIQUE(`slug`)
);
--> statement-breakpoint
CREATE TABLE `quiz_leads` (
	`id` int AUTO_INCREMENT NOT NULL,
	`user_id` int,
	`session_id` varchar(80),
	`name` varchar(120),
	`phone` varchar(40),
	`email` varchar(160),
	`marketing_consent` boolean NOT NULL DEFAULT false,
	`personality_slug` varchar(80),
	`answers` text,
	`matched_product_ids` text,
	`created_at` timestamp NOT NULL DEFAULT (now()),
	CONSTRAINT `quiz_leads_id` PRIMARY KEY(`id`)
);
--> statement-breakpoint
CREATE TABLE `quiz_options` (
	`id` int AUTO_INCREMENT NOT NULL,
	`question_key` varchar(50) NOT NULL,
	`option_key` varchar(60) NOT NULL,
	`label` varchar(150) NOT NULL,
	`description` text,
	`icon` varchar(30) DEFAULT '✨',
	`sort_order` int NOT NULL DEFAULT 1,
	`tag_mapping` text NOT NULL,
	`is_enabled` boolean NOT NULL DEFAULT true,
	`created_at` timestamp NOT NULL DEFAULT (now()),
	CONSTRAINT `quiz_options_id` PRIMARY KEY(`id`)
);
--> statement-breakpoint
CREATE TABLE `quiz_personalities` (
	`id` int AUTO_INCREMENT NOT NULL,
	`slug` varchar(80) NOT NULL,
	`name` varchar(160) NOT NULL,
	`tagline` varchar(255) NOT NULL,
	`description` text NOT NULL,
	`badge` varchar(80) DEFAULT 'Pure Heritage',
	`recommended_sweet` varchar(120),
	`hero_image_url` text,
	`criteria` text,
	`created_at` timestamp NOT NULL DEFAULT (now()),
	CONSTRAINT `quiz_personalities_id` PRIMARY KEY(`id`),
	CONSTRAINT `quiz_personalities_slug_unique` UNIQUE(`slug`)
);
--> statement-breakpoint
CREATE TABLE `quiz_questions` (
	`id` int AUTO_INCREMENT NOT NULL,
	`question_key` varchar(50) NOT NULL,
	`title` varchar(200) NOT NULL,
	`subtitle` text,
	`step_number` int NOT NULL,
	`icon` varchar(30) DEFAULT '🍯',
	`weight` int NOT NULL DEFAULT 20,
	`is_strict_filter` boolean NOT NULL DEFAULT false,
	`is_enabled` boolean NOT NULL DEFAULT true,
	`created_at` timestamp NOT NULL DEFAULT (now()),
	CONSTRAINT `quiz_questions_id` PRIMARY KEY(`id`),
	CONSTRAINT `quiz_questions_question_key_unique` UNIQUE(`question_key`)
);
--> statement-breakpoint
CREATE TABLE `quiz_settings` (
	`id` int AUTO_INCREMENT NOT NULL,
	`is_enabled` boolean NOT NULL DEFAULT true,
	`lead_capture_enabled` boolean NOT NULL DEFAULT true,
	`lead_capture_heading` varchar(200) NOT NULL DEFAULT 'Where should we send your mithai match?',
	`lead_capture_subheading` text NOT NULL DEFAULT ('Save your personalized taste profile & unlock a special festive welcome code.'),
	`max_results` int NOT NULL DEFAULT 4,
	`combo_discount_percent` int NOT NULL DEFAULT 10,
	`allergy_disclaimer` text NOT NULL DEFAULT ('Please note: While we follow strict preparation protocols, all products are handcrafted in a facility handling dairy, ghee, and nuts. Check product ingredient details for severe allergies.'),
	`pinned_product_id` int,
	`updated_at` timestamp NOT NULL DEFAULT (now()),
	CONSTRAINT `quiz_settings_id` PRIMARY KEY(`id`)
);
--> statement-breakpoint
CREATE TABLE `return_requests` (
	`id` int AUTO_INCREMENT NOT NULL,
	`order_id` int NOT NULL,
	`order_number` varchar(80) NOT NULL,
	`customer_name` varchar(160) NOT NULL,
	`customer_phone` varchar(30) NOT NULL,
	`customer_email` varchar(160),
	`reason` varchar(60) NOT NULL,
	`reason_label` varchar(120) NOT NULL,
	`description` text NOT NULL,
	`photo_url` text NOT NULL,
	`status` varchar(40) NOT NULL DEFAULT 'requested',
	`admin_notes` text,
	`refund_amount` int NOT NULL DEFAULT 0,
	`requested_at` timestamp NOT NULL DEFAULT (now()),
	`updated_at` timestamp NOT NULL DEFAULT (now()),
	CONSTRAINT `return_requests_id` PRIMARY KEY(`id`)
);
--> statement-breakpoint
CREATE TABLE `reviews` (
	`id` int AUTO_INCREMENT NOT NULL,
	`product_id` int NOT NULL,
	`user_id` int,
	`user_name` varchar(160) NOT NULL DEFAULT 'Customer',
	`rating` int NOT NULL,
	`comment` text NOT NULL,
	`is_verified` boolean NOT NULL DEFAULT false,
	`created_at` timestamp NOT NULL DEFAULT (now()),
	CONSTRAINT `reviews_id` PRIMARY KEY(`id`)
);
--> statement-breakpoint
CREATE TABLE `role_permissions` (
	`id` int AUTO_INCREMENT NOT NULL,
	`role_id` int NOT NULL,
	`permission_id` int NOT NULL,
	`created_at` timestamp NOT NULL DEFAULT (now()),
	CONSTRAINT `role_permissions_id` PRIMARY KEY(`id`),
	CONSTRAINT `role_perm_idx` UNIQUE(`role_id`,`permission_id`)
);
--> statement-breakpoint
CREATE TABLE `roles` (
	`id` int AUTO_INCREMENT NOT NULL,
	`name` varchar(80) NOT NULL,
	`slug` varchar(80) NOT NULL,
	`description` text,
	`is_active` boolean NOT NULL DEFAULT true,
	`is_system` boolean NOT NULL DEFAULT false,
	`created_at` timestamp NOT NULL DEFAULT (now()),
	CONSTRAINT `roles_id` PRIMARY KEY(`id`),
	CONSTRAINT `roles_slug_unique` UNIQUE(`slug`)
);
--> statement-breakpoint
CREATE TABLE `serviceable_pincodes` (
	`id` int AUTO_INCREMENT NOT NULL,
	`pincode` varchar(12) NOT NULL,
	`store_id` int,
	`city` varchar(80) NOT NULL DEFAULT 'Kalol',
	`state` varchar(80) NOT NULL DEFAULT 'Gujarat',
	`delivery_enabled` boolean NOT NULL DEFAULT true,
	`delivery_charge` int NOT NULL DEFAULT 49,
	`minimum_order` int NOT NULL DEFAULT 0,
	`estimated_delivery_time` varchar(100) NOT NULL DEFAULT 'Today by 6:30 PM',
	`is_express` boolean NOT NULL DEFAULT true,
	`created_at` timestamp NOT NULL DEFAULT (now()),
	CONSTRAINT `serviceable_pincodes_id` PRIMARY KEY(`id`)
);
--> statement-breakpoint
CREATE TABLE `slogan_analytics` (
	`id` int AUTO_INCREMENT NOT NULL,
	`slogan_id` int,
	`views_count` int DEFAULT 0,
	`clicks_count` int DEFAULT 0,
	`add_to_cart_count` int DEFAULT 0,
	`last_tracked_at` timestamp DEFAULT (now()),
	CONSTRAINT `slogan_analytics_id` PRIMARY KEY(`id`)
);
--> statement-breakpoint
CREATE TABLE `slogan_settings` (
	`id` int AUTO_INCREMENT NOT NULL,
	`enabled` boolean DEFAULT true,
	`location` varchar(60) DEFAULT 'between_categories_bestsellers',
	`show_countdown` boolean DEFAULT true,
	`show_past_archive` boolean DEFAULT true,
	`show_share_button` boolean DEFAULT true,
	`show_announcement_strip` boolean DEFAULT true,
	`auto_rotate_enabled` boolean DEFAULT true,
	`rotation_mode` varchar(30) DEFAULT 'sequential',
	`fallback_slogan_text` varchar(255) DEFAULT 'Pure *Desi Ghee*. Pure *Tradition*. Handcrafted in Kalol.',
	`fallback_sub_text` text DEFAULT ('Experience our royal Shuddh Desi Ghee sweets fresh from our morning bhatti.'),
	`fallback_product_id` int,
	`updated_at` timestamp DEFAULT (now()),
	CONSTRAINT `slogan_settings_id` PRIMARY KEY(`id`)
);
--> statement-breakpoint
CREATE TABLE `slogan_templates` (
	`id` int AUTO_INCREMENT NOT NULL,
	`title` varchar(150) NOT NULL,
	`template_text` varchar(255) NOT NULL,
	`template_sub_text` text,
	`category` varchar(80) DEFAULT 'general',
	`season_or_festival` varchar(80),
	`suggested_theme_color` varchar(40) DEFAULT '#dfb755',
	`created_at` timestamp DEFAULT (now()),
	CONSTRAINT `slogan_templates_id` PRIMARY KEY(`id`)
);
--> statement-breakpoint
CREATE TABLE `slogans` (
	`id` int AUTO_INCREMENT NOT NULL,
	`text` varchar(255) NOT NULL,
	`sub_text` text,
	`text_hi` varchar(255),
	`sub_text_hi` text,
	`text_gu` varchar(255),
	`sub_text_gu` text,
	`product_id` int,
	`custom_image_url` text,
	`theme_color` varchar(40) DEFAULT '#dfb755',
	`bg_style` varchar(40) DEFAULT 'glass_aurora',
	`button_text` varchar(80) DEFAULT 'Shop Sweet of the Week →',
	`button_link` varchar(255),
	`story_line` text,
	`badges_json` text,
	`start_at` timestamp,
	`end_at` timestamp,
	`status` varchar(30) DEFAULT 'scheduled',
	`created_by` int,
	`created_at` timestamp DEFAULT (now()),
	`updated_at` timestamp DEFAULT (now()),
	CONSTRAINT `slogans_id` PRIMARY KEY(`id`)
);
--> statement-breakpoint
CREATE TABLE `sms_logs` (
	`id` int AUTO_INCREMENT NOT NULL,
	`order_number` varchar(40),
	`recipient_phone` varchar(30) NOT NULL,
	`recipient_name` varchar(160) NOT NULL,
	`message` text NOT NULL,
	`sender_id` varchar(20) NOT NULL DEFAULT 'VRDYNI',
	`status` varchar(40) NOT NULL DEFAULT 'Delivered',
	`created_at` timestamp NOT NULL DEFAULT (now()),
	CONSTRAINT `sms_logs_id` PRIMARY KEY(`id`)
);
--> statement-breakpoint
CREATE TABLE `stores` (
	`id` int AUTO_INCREMENT NOT NULL,
	`name` varchar(160) NOT NULL,
	`address` text NOT NULL,
	`city` varchar(80) NOT NULL,
	`pincode` varchar(12) NOT NULL,
	`phone` varchar(20) NOT NULL,
	`hours` varchar(80) NOT NULL,
	`opening_time` varchar(20) NOT NULL DEFAULT '08:00',
	`closing_time` varchar(20) NOT NULL DEFAULT '22:30',
	`slot_interval_minutes` int NOT NULL DEFAULT 60,
	`slot_capacity` int NOT NULL DEFAULT 10,
	`prep_time_minutes` int NOT NULL DEFAULT 45,
	`pickup_radius_km` decimal(5,2) NOT NULL DEFAULT '10.00',
	`delivery_enabled` boolean NOT NULL DEFAULT true,
	`weekly_off` varchar(30) DEFAULT '',
	`delivery_charge` int NOT NULL DEFAULT 49,
	`min_order_amount` int NOT NULL DEFAULT 0,
	`free_delivery_threshold` int NOT NULL DEFAULT 799,
	`is_active` boolean NOT NULL DEFAULT true,
	`pickup_enabled` boolean NOT NULL DEFAULT true,
	`holidays` text,
	`lat` decimal(10,6) NOT NULL,
	`lng` decimal(10,6) NOT NULL,
	`map_url` text,
	CONSTRAINT `stores_id` PRIMARY KEY(`id`)
);
--> statement-breakpoint
CREATE TABLE `tracking_tokens` (
	`id` int AUTO_INCREMENT NOT NULL,
	`order_id` int NOT NULL,
	`order_number` varchar(40) NOT NULL,
	`token` varchar(64) NOT NULL,
	`fulfillment_type` varchar(20) NOT NULL DEFAULT 'pickup',
	`expires_at` timestamp,
	`created_at` timestamp NOT NULL DEFAULT (now()),
	CONSTRAINT `tracking_tokens_id` PRIMARY KEY(`id`),
	CONSTRAINT `tracking_tokens_token_unique` UNIQUE(`token`)
);
--> statement-breakpoint
CREATE TABLE `unserviceable_pincode_logs` (
	`id` int AUTO_INCREMENT NOT NULL,
	`pincode` varchar(12) NOT NULL,
	`ip_address` varchar(64),
	`source` varchar(40) DEFAULT 'checkout',
	`created_at` timestamp NOT NULL DEFAULT (now()),
	CONSTRAINT `unserviceable_pincode_logs_id` PRIMARY KEY(`id`)
);
--> statement-breakpoint
CREATE TABLE `user_quiz_results` (
	`id` int AUTO_INCREMENT NOT NULL,
	`user_id` int,
	`session_id` varchar(80),
	`personality_slug` varchar(80) NOT NULL,
	`personality_name` varchar(160) NOT NULL,
	`answers` text NOT NULL,
	`matched_products_json` text NOT NULL,
	`created_at` timestamp NOT NULL DEFAULT (now()),
	CONSTRAINT `user_quiz_results_id` PRIMARY KEY(`id`)
);
--> statement-breakpoint
CREATE TABLE `users` (
	`id` int AUTO_INCREMENT NOT NULL,
	`name` varchar(120) NOT NULL,
	`email` varchar(160) NOT NULL,
	`phone` varchar(20) NOT NULL,
	`password_hash` text NOT NULL,
	`role` varchar(20) NOT NULL DEFAULT 'customer',
	`status` varchar(20) NOT NULL DEFAULT 'active',
	`must_change_password` boolean NOT NULL DEFAULT false,
	`access_type` varchar(20) NOT NULL DEFAULT 'full',
	`store_id` int,
	`two_factor_enabled` boolean NOT NULL DEFAULT false,
	`two_factor_secret` text,
	`two_factor_method` varchar(20) NOT NULL DEFAULT 'totp',
	`avatar_url` text,
	`bonus_points` int NOT NULL DEFAULT 0,
	`preferences` text,
	`last_login_at` timestamp,
	`created_at` timestamp NOT NULL DEFAULT (now()),
	CONSTRAINT `users_id` PRIMARY KEY(`id`),
	CONSTRAINT `users_email_unique` UNIQUE(`email`)
);
--> statement-breakpoint
CREATE TABLE `welcome_offer_leads` (
	`id` int AUTO_INCREMENT NOT NULL,
	`contact` varchar(160) NOT NULL,
	`contact_type` varchar(20) NOT NULL DEFAULT 'unknown',
	`coupon_code` varchar(40) NOT NULL DEFAULT 'FIRST10',
	`discount_percent` int NOT NULL DEFAULT 10,
	`marketing_consent` boolean NOT NULL DEFAULT true,
	`source_url` varchar(255) DEFAULT '/',
	`status` varchar(20) NOT NULL DEFAULT 'claimed',
	`claimed_at` timestamp NOT NULL DEFAULT (now()),
	CONSTRAINT `welcome_offer_leads_id` PRIMARY KEY(`id`),
	CONSTRAINT `welcome_offer_leads_contact_unique` UNIQUE(`contact`)
);
--> statement-breakpoint
CREATE TABLE `wishlist_items` (
	`id` int AUTO_INCREMENT NOT NULL,
	`user_id` int NOT NULL,
	`product_id` int NOT NULL,
	`created_at` timestamp NOT NULL DEFAULT (now()),
	CONSTRAINT `wishlist_items_id` PRIMARY KEY(`id`),
	CONSTRAINT `wishlist_user_product` UNIQUE(`user_id`,`product_id`)
);
--> statement-breakpoint
ALTER TABLE `addresses` ADD CONSTRAINT `addresses_user_id_users_id_fk` FOREIGN KEY (`user_id`) REFERENCES `users`(`id`) ON DELETE no action ON UPDATE no action;--> statement-breakpoint
ALTER TABLE `cart_items` ADD CONSTRAINT `cart_items_user_id_users_id_fk` FOREIGN KEY (`user_id`) REFERENCES `users`(`id`) ON DELETE no action ON UPDATE no action;--> statement-breakpoint
ALTER TABLE `cart_items` ADD CONSTRAINT `cart_items_variant_id_product_variants_id_fk` FOREIGN KEY (`variant_id`) REFERENCES `product_variants`(`id`) ON DELETE no action ON UPDATE no action;--> statement-breakpoint
ALTER TABLE `customer_notification_reads` ADD CONSTRAINT `customer_notification_reads_notification_id_customer_notifications_id_fk` FOREIGN KEY (`notification_id`) REFERENCES `customer_notifications`(`id`) ON DELETE cascade ON UPDATE no action;--> statement-breakpoint
ALTER TABLE `customer_notification_reads` ADD CONSTRAINT `customer_notification_reads_user_id_users_id_fk` FOREIGN KEY (`user_id`) REFERENCES `users`(`id`) ON DELETE cascade ON UPDATE no action;--> statement-breakpoint
ALTER TABLE `customer_notifications` ADD CONSTRAINT `customer_notifications_user_id_users_id_fk` FOREIGN KEY (`user_id`) REFERENCES `users`(`id`) ON DELETE cascade ON UPDATE no action;--> statement-breakpoint
ALTER TABLE `invoices` ADD CONSTRAINT `invoices_order_id_orders_id_fk` FOREIGN KEY (`order_id`) REFERENCES `orders`(`id`) ON DELETE no action ON UPDATE no action;--> statement-breakpoint
ALTER TABLE `kitchen_cameras` ADD CONSTRAINT `kitchen_cameras_store_id_stores_id_fk` FOREIGN KEY (`store_id`) REFERENCES `stores`(`id`) ON DELETE no action ON UPDATE no action;--> statement-breakpoint
ALTER TABLE `order_items` ADD CONSTRAINT `order_items_order_id_orders_id_fk` FOREIGN KEY (`order_id`) REFERENCES `orders`(`id`) ON DELETE no action ON UPDATE no action;--> statement-breakpoint
ALTER TABLE `order_items` ADD CONSTRAINT `order_items_variant_id_product_variants_id_fk` FOREIGN KEY (`variant_id`) REFERENCES `product_variants`(`id`) ON DELETE no action ON UPDATE no action;--> statement-breakpoint
ALTER TABLE `order_media` ADD CONSTRAINT `order_media_order_id_orders_id_fk` FOREIGN KEY (`order_id`) REFERENCES `orders`(`id`) ON DELETE no action ON UPDATE no action;--> statement-breakpoint
ALTER TABLE `order_status_history` ADD CONSTRAINT `order_status_history_order_id_orders_id_fk` FOREIGN KEY (`order_id`) REFERENCES `orders`(`id`) ON DELETE no action ON UPDATE no action;--> statement-breakpoint
ALTER TABLE `orders` ADD CONSTRAINT `orders_user_id_users_id_fk` FOREIGN KEY (`user_id`) REFERENCES `users`(`id`) ON DELETE no action ON UPDATE no action;--> statement-breakpoint
ALTER TABLE `payments` ADD CONSTRAINT `payments_order_id_orders_id_fk` FOREIGN KEY (`order_id`) REFERENCES `orders`(`id`) ON DELETE no action ON UPDATE no action;--> statement-breakpoint
ALTER TABLE `payments` ADD CONSTRAINT `payments_user_id_users_id_fk` FOREIGN KEY (`user_id`) REFERENCES `users`(`id`) ON DELETE no action ON UPDATE no action;--> statement-breakpoint
ALTER TABLE `product_quiz_tags` ADD CONSTRAINT `product_quiz_tags_product_id_products_id_fk` FOREIGN KEY (`product_id`) REFERENCES `products`(`id`) ON DELETE no action ON UPDATE no action;--> statement-breakpoint
ALTER TABLE `product_variants` ADD CONSTRAINT `product_variants_product_id_products_id_fk` FOREIGN KEY (`product_id`) REFERENCES `products`(`id`) ON DELETE no action ON UPDATE no action;--> statement-breakpoint
ALTER TABLE `products` ADD CONSTRAINT `products_category_id_categories_id_fk` FOREIGN KEY (`category_id`) REFERENCES `categories`(`id`) ON DELETE no action ON UPDATE no action;--> statement-breakpoint
ALTER TABLE `quiz_leads` ADD CONSTRAINT `quiz_leads_user_id_users_id_fk` FOREIGN KEY (`user_id`) REFERENCES `users`(`id`) ON DELETE no action ON UPDATE no action;--> statement-breakpoint
ALTER TABLE `return_requests` ADD CONSTRAINT `return_requests_order_id_orders_id_fk` FOREIGN KEY (`order_id`) REFERENCES `orders`(`id`) ON DELETE no action ON UPDATE no action;--> statement-breakpoint
ALTER TABLE `reviews` ADD CONSTRAINT `reviews_product_id_products_id_fk` FOREIGN KEY (`product_id`) REFERENCES `products`(`id`) ON DELETE no action ON UPDATE no action;--> statement-breakpoint
ALTER TABLE `reviews` ADD CONSTRAINT `reviews_user_id_users_id_fk` FOREIGN KEY (`user_id`) REFERENCES `users`(`id`) ON DELETE no action ON UPDATE no action;--> statement-breakpoint
ALTER TABLE `serviceable_pincodes` ADD CONSTRAINT `serviceable_pincodes_store_id_stores_id_fk` FOREIGN KEY (`store_id`) REFERENCES `stores`(`id`) ON DELETE no action ON UPDATE no action;--> statement-breakpoint
ALTER TABLE `slogan_analytics` ADD CONSTRAINT `slogan_analytics_slogan_id_slogans_id_fk` FOREIGN KEY (`slogan_id`) REFERENCES `slogans`(`id`) ON DELETE no action ON UPDATE no action;--> statement-breakpoint
ALTER TABLE `slogans` ADD CONSTRAINT `slogans_product_id_products_id_fk` FOREIGN KEY (`product_id`) REFERENCES `products`(`id`) ON DELETE no action ON UPDATE no action;--> statement-breakpoint
ALTER TABLE `slogans` ADD CONSTRAINT `slogans_created_by_users_id_fk` FOREIGN KEY (`created_by`) REFERENCES `users`(`id`) ON DELETE no action ON UPDATE no action;--> statement-breakpoint
ALTER TABLE `tracking_tokens` ADD CONSTRAINT `tracking_tokens_order_id_orders_id_fk` FOREIGN KEY (`order_id`) REFERENCES `orders`(`id`) ON DELETE no action ON UPDATE no action;--> statement-breakpoint
ALTER TABLE `user_quiz_results` ADD CONSTRAINT `user_quiz_results_user_id_users_id_fk` FOREIGN KEY (`user_id`) REFERENCES `users`(`id`) ON DELETE no action ON UPDATE no action;--> statement-breakpoint
ALTER TABLE `wishlist_items` ADD CONSTRAINT `wishlist_items_user_id_users_id_fk` FOREIGN KEY (`user_id`) REFERENCES `users`(`id`) ON DELETE no action ON UPDATE no action;--> statement-breakpoint
ALTER TABLE `wishlist_items` ADD CONSTRAINT `wishlist_items_product_id_products_id_fk` FOREIGN KEY (`product_id`) REFERENCES `products`(`id`) ON DELETE no action ON UPDATE no action;--> statement-breakpoint
CREATE INDEX `idx_serv_pincode` ON `serviceable_pincodes` (`pincode`);--> statement-breakpoint
CREATE INDEX `idx_serv_store_id` ON `serviceable_pincodes` (`store_id`);