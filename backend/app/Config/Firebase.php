<?php

namespace Config;

use CodeIgniter\Config\BaseConfig;

/** Push messages to the mobile application through Firebase Cloud Messaging. See docs/MOBILE-SETUP.md. */
class Firebase extends BaseConfig
{
    /** Key file of the Firebase service account (JSON). Docker Compose puts it there; an empty file means: no push messages. */
    public string $credentialsFile = '/run/secrets/firebase_service_account';
}
