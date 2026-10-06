package com.watchbridge.ui.screens

import androidx.compose.foundation.layout.PaddingValues
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.activity.compose.rememberLauncherForActivityResult
import androidx.activity.result.contract.ActivityResultContracts
import androidx.compose.runtime.Composable
import androidx.compose.runtime.collectAsState
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateMapOf
import androidx.compose.runtime.remember
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.res.painterResource
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.text.style.TextOverflow
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import androidx.wear.compose.foundation.lazy.AutoCenteringParams
import androidx.wear.compose.foundation.lazy.ScalingLazyColumn
import androidx.wear.compose.foundation.lazy.rememberScalingLazyListState
import androidx.wear.compose.material.Icon
import androidx.wear.compose.material.MaterialTheme
import androidx.wear.compose.material.Text
import androidx.wear.compose.material.ToggleChip
import androidx.wear.compose.material.ToggleChipDefaults
import com.watchbridge.ancs.AncsConstants
import com.watchbridge.notification.AppNameResolver
import com.watchbridge.notification.NotificationIcons
import com.watchbridge.settings.SettingsManager
import com.watchbridge.ui.components.WatchBridgeScaffold
import com.watchbridge.call.WatchCalls

@Composable
fun SettingsScreen(settings: SettingsManager) {
    val vibration by settings.vibrationEnabled.collectAsState()
    val respectDnd by settings.respectDnd.collectAsState()
    val showPreExisting by settings.showPreExisting.collectAsState()
    val showSilent by settings.showSilent.collectAsState()
    val showPhoneInfo by settings.showPhoneInfo.collectAsState()
    val callsOnWatch by settings.callsOnWatch.collectAsState()

    val categoryFilters = settings.getAllCategoryFilters()
    val listState = rememberScalingLazyListState()

    val context = LocalContext.current
    // Turning "Answer calls on watch" on needs the phone permissions first
    val callPermissionLauncher = rememberLauncherForActivityResult(
        ActivityResultContracts.RequestMultiplePermissions()
    ) { results -> settings.setCallsOnWatch(results.values.all { it }) }

    // Apps seen so far, with their toggle state kept in Compose so a tap redraws right away
    val appNames = remember { AppNameResolver(context) }
    val appFilters = remember {
        mutableStateMapOf<String, Boolean>().apply {
            settings.getSeenApps().forEach { put(it, settings.isAppEnabled(it)) }
        }
    }

    WatchBridgeScaffold(listState = listState) {
        ScalingLazyColumn(
            modifier = Modifier.fillMaxSize(),
            state = listState,
            horizontalAlignment = Alignment.CenterHorizontally,
            contentPadding = PaddingValues(top = 28.dp, start = 10.dp, end = 10.dp, bottom = 48.dp),
            autoCentering = AutoCenteringParams()
        ) {
            item {
                Text(
                    text = "Configurações",
                    style = MaterialTheme.typography.title3,
                    color = MaterialTheme.colors.primary,
                    textAlign = TextAlign.Center,
                    modifier = Modifier.padding(bottom = 8.dp)
                )
            }

            // General settings header
            item { SectionHeader("GERAL") }

            item {
                SettingsToggle(
                    label = "Vibração",
                    secondaryLabel = "Vibrar nas notificações (chamadas sempre vibram)",
                    checked = vibration,
                    onCheckedChange = { settings.setVibrationEnabled(it) }
                )
            }

            item {
                SettingsToggle(
                    label = "Respeitar Não Perturbe",
                    secondaryLabel = "Silenciar quando o relógio estiver em Não Perturbe",
                    checked = respectDnd,
                    onCheckedChange = { settings.setRespectDnd(it) }
                )
            }

            item {
                SettingsToggle(
                    label = "Mostrar antigas",
                    secondaryLabel = "Notificações de antes de conectar",
                    checked = showPreExisting,
                    onCheckedChange = { settings.setShowPreExisting(it) }
                )
            }

            item {
                SettingsToggle(
                    label = "Mostrar silenciosas",
                    secondaryLabel = "Notificações silenciadas no iPhone",
                    checked = showSilent,
                    onCheckedChange = { settings.setShowSilent(it) }
                )
            }

            item {
                SettingsToggle(
                    label = "Atender no relógio",
                    secondaryLabel = "Falar pelo relógio quando ele for o áudio Bluetooth do iPhone",
                    checked = callsOnWatch && WatchCalls.hasPermissions(context),
                    onCheckedChange = { enable ->
                        if (enable && !WatchCalls.hasPermissions(context)) {
                            callPermissionLauncher.launch(WatchCalls.PERMISSIONS)
                        } else {
                            settings.setCallsOnWatch(enable)
                        }
                    }
                )
            }

            if (callsOnWatch) {
                item {
                    HintText(
                        "Para o áudio das chamadas, conecte uma vez: no iPhone, " +
                            "Ajustes → Bluetooth → toque neste relógio"
                    )
                }
            }

            item {
                SettingsToggle(
                    label = "Info do iPhone no bloco",
                    secondaryLabel = "Nome e bateria do iPhone no bloco de conexão",
                    checked = showPhoneInfo,
                    onCheckedChange = { settings.setShowPhoneInfo(it) }
                )
            }

            // Per-app filter
            item { SectionHeader("APPS") }

            if (appFilters.isEmpty()) {
                item { HintText("Os apps aparecem aqui depois da primeira notificação de cada um") }
            }

            for (bundleId in appFilters.keys.sortedBy { appNames.getDisplayName(it).lowercase() }) {
                item {
                    SettingsToggle(
                        label = appNames.getDisplayName(bundleId),
                        checked = appFilters[bundleId] ?: true,
                        onCheckedChange = {
                            settings.setAppEnabled(bundleId, it)
                            appFilters[bundleId] = it
                        }
                    )
                }
            }

            // Category filters header
            item { SectionHeader("CATEGORIAS") }

            val categories = listOf(
                AncsConstants.CATEGORY_INCOMING_CALL to "Chamadas recebidas",
                AncsConstants.CATEGORY_MISSED_CALL to "Chamadas perdidas",
                AncsConstants.CATEGORY_VOICEMAIL to "Correio de voz",
                AncsConstants.CATEGORY_SOCIAL to "Social",
                AncsConstants.CATEGORY_SCHEDULE to "Agenda",
                AncsConstants.CATEGORY_EMAIL to "E-mail",
                AncsConstants.CATEGORY_NEWS to "Notícias",
                AncsConstants.CATEGORY_HEALTH_AND_FITNESS to "Saúde e fitness",
                AncsConstants.CATEGORY_BUSINESS_AND_FINANCE to "Negócios e finanças",
                AncsConstants.CATEGORY_LOCATION to "Localização",
                AncsConstants.CATEGORY_ENTERTAINMENT to "Entretenimento",
                AncsConstants.CATEGORY_OTHER to "Outros"
            )

            for ((catId, catName) in categories) {
                item {
                    CategoryToggle(
                        label = catName,
                        categoryId = catId,
                        checked = categoryFilters[catId] ?: true,
                        onCheckedChange = { settings.setCategoryEnabled(catId, it) }
                    )
                }
            }
        }
    }
}

@Composable
private fun HintText(text: String) {
    Text(
        text = text,
        style = MaterialTheme.typography.caption3,
        color = MaterialTheme.colors.onSurfaceVariant,
        textAlign = TextAlign.Center,
        modifier = Modifier.padding(horizontal = 8.dp, vertical = 2.dp)
    )
}

@Composable
private fun SectionHeader(title: String) {
    Text(
        text = title,
        style = MaterialTheme.typography.caption1.copy(letterSpacing = 1.5.sp),
        color = MaterialTheme.colors.primary,
        modifier = Modifier.padding(top = 12.dp, bottom = 4.dp)
    )
}

@Composable
private fun SettingsToggle(
    label: String,
    secondaryLabel: String? = null,
    checked: Boolean,
    onCheckedChange: (Boolean) -> Unit
) {
    ToggleChip(
        checked = checked,
        onCheckedChange = onCheckedChange,
        label = {
            Text(
                text = label,
                style = MaterialTheme.typography.body2,
                maxLines = 1,
                overflow = TextOverflow.Ellipsis
            )
        },
        secondaryLabel = if (secondaryLabel != null) {
            {
                Text(
                    text = secondaryLabel,
                    style = MaterialTheme.typography.caption3,
                    color = MaterialTheme.colors.onSurfaceVariant,
                    maxLines = 2
                )
            }
        } else null,
        toggleControl = {
            Icon(
                imageVector = ToggleChipDefaults.switchIcon(checked = checked),
                contentDescription = if (checked) "Ligado" else "Desligado"
            )
        },
        modifier = Modifier.fillMaxWidth()
    )
}

@Composable
private fun CategoryToggle(
    label: String,
    categoryId: Byte,
    checked: Boolean,
    onCheckedChange: (Boolean) -> Unit
) {
    ToggleChip(
        checked = checked,
        onCheckedChange = onCheckedChange,
        label = {
            Text(
                text = label,
                style = MaterialTheme.typography.body2,
                maxLines = 1
            )
        },
        appIcon = {
            Icon(
                painter = painterResource(NotificationIcons.iconForCategory(categoryId)),
                contentDescription = null,
                modifier = Modifier.size(18.dp)
            )
        },
        toggleControl = {
            Icon(
                imageVector = ToggleChipDefaults.switchIcon(checked = checked),
                contentDescription = if (checked) "Ligado" else "Desligado"
            )
        },
        modifier = Modifier.fillMaxWidth()
    )
}
