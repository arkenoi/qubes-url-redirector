/*
 * Copyright (C) 2026 qubes-url-redirector fork contributors
 *
 * This file is part of qubes-url-redirector.
 *
 * qubes-url-redirector is free software: you can redistribute it and/or modify
 * it under the terms of the GNU General Public License as published by
 * the Free Software Foundation, either version 3 of the License, or
 * (at your option) any later version.
 *
 * qubes-url-redirector is distributed in the hope that it will be useful,
 * but WITHOUT ANY WARRANTY; without even the implied warranty of
 * MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
 * GNU General Public License for more details.
 *
 * You should have received a copy of the GNU General Public License
 * along with qubes-url-redirector.  If not, see <http://www.gnu.org/licenses/>.
 *
 * qur-terminal-menu: GTK 3 module for xfce4-terminal.
 *
 * Adds "Open Link in Disposable Qube" and "Open Link in Qube" below the
 * "Open Link" entry of the menu shown when a link is right clicked.
 * It does nothing in the other applications.
 *
 * xfce4-terminal has no plugin interface, so the module relies on how the
 * terminal builds that menu (terminal/terminal-widget.c, checked with 1.2.0):
 * the "Open Link" item carries the link in the "terminal-widget-link" data and
 * its type in "terminal-widget-link-type". If a future version changes it the
 * entries simply don't appear.
 *
 * Built without GTK headers (the prototypes below are the stable GTK 3 ABI):
 *   cc -O2 -shared -fPIC -Wl,--no-as-needed -Wl,-z,defs -o libqur-terminal-menu.so \
 *      qur-terminal-menu.c -l:libgtk-3.so.0 -l:libgobject-2.0.so.0 -l:libglib-2.0.so.0
 * GTK is linked explicitly because some applications load it privately.
 */
#include <string.h>

typedef int gboolean; typedef unsigned int guint; typedef unsigned long gulong;
typedef unsigned long GType; typedef void *gpointer;
typedef struct _GList { gpointer data; struct _GList *next, *prev; } GList;
typedef gboolean (*GSignalEmissionHook)(void *ihint, guint n, const void *params, gpointer data);

extern GType gtk_widget_get_type(void), gtk_menu_get_type(void);
extern guint g_signal_lookup(const char *name, GType t);
extern gulong g_signal_add_emission_hook(guint id, unsigned int detail, GSignalEmissionHook h, gpointer d, void *destroy);
extern gulong g_signal_connect_data(gpointer inst, const char *sig, void *cb, gpointer d, void *destroy, int flags);
extern gulong g_signal_connect_object(gpointer inst, const char *sig, void *cb, gpointer obj, int flags);
extern gpointer g_value_get_object(const void *value);
extern gpointer g_type_class_ref(GType t);
extern gboolean g_type_check_instance_is_a(gpointer inst, GType t);
extern gpointer g_object_get_data(gpointer o, const char *k);
extern void g_object_set_data(gpointer o, const char *k, gpointer v);
extern void g_object_set_data_full(gpointer o, const char *k, gpointer v, void *destroy);
extern GList *gtk_container_get_children(gpointer container);
extern void g_list_free(GList *l);
extern gpointer gtk_menu_item_new_with_label(const char *label);
extern void gtk_menu_shell_insert(gpointer shell, gpointer child, int position);
extern void gtk_widget_show(gpointer w);
extern void gtk_widget_destroy(gpointer w);
extern const char *g_get_prgname(void);
extern char *g_strdup(const char *s);
extern char *g_strconcat(const char *s, ...);
extern void g_free(gpointer p);
extern gboolean g_spawn_async(const char *wd, char **argv, char **envp, int flags,
                              void *setup, gpointer data, int *pid, void **error);
extern void g_clear_error(void **error);

#define G_CONNECT_SWAPPED 2
#define G_SPAWN_SEARCH_PATH 4

/* PatternType of terminal-widget.c */
#define PATTERN_TYPE_FULL_HTTP 1
#define PATTERN_TYPE_HTTP 2

#define LINK_KEY "terminal-widget-link"
#define LINK_TYPE_KEY "terminal-widget-link-type"
#define URL_KEY "qur-url"
#define DONE_KEY "qur-done"

static void spawn(char **argv)
{
    void *error = 0;
    if (!g_spawn_async(0, argv, 0, G_SPAWN_SEARCH_PATH, 0, 0, 0, &error))
        g_clear_error(&error);
}

static void on_open_in_dvm(gpointer item, gpointer data)
{
    (void)data;
    char *url = g_object_get_data(item, URL_KEY);
    char *argv[] = { "qvm-open-in-dvm", "--", url, 0 };
    if (url) spawn(argv);
}

static void on_open_in_qube(gpointer item, gpointer data)
{
    (void)data;
    char *url = g_object_get_data(item, URL_KEY);
    char *argv[] = { "qvm-open-in-vm", "--", "@default", url, 0 };
    if (url) spawn(argv);
}

/* the http(s) URL of the link (to be freed), or 0 */
static char *link_url(gpointer open_item)
{
    const char *link = g_object_get_data(open_item, LINK_KEY);
    const int *type = g_object_get_data(open_item, LINK_TYPE_KEY);

    if (!link || !type)
        return 0;
    if (*type == PATTERN_TYPE_HTTP)             /* e.g. www.example.com */
        return g_strconcat("http://", link, (char *)0);
    if (*type == PATTERN_TYPE_FULL_HTTP &&
        (!strncmp(link, "http://", 7) || !strncmp(link, "https://", 8)))
        return g_strdup(link);
    return 0;
}

static void add_item(gpointer menu, gpointer open_item, int position,
                     const char *label, void *callback, const char *url)
{
    gpointer item = gtk_menu_item_new_with_label(label);
    g_object_set_data_full(item, URL_KEY, g_strdup(url), g_free);
    g_signal_connect_data(item, "activate", callback, 0, 0, 0);
    /* the terminal destroys its link items when the menu is closed: follow them */
    g_signal_connect_object(open_item, "destroy", (void *)gtk_widget_destroy, item, G_CONNECT_SWAPPED);
    gtk_menu_shell_insert(menu, item, position);
    gtk_widget_show(item);
}

static void extend_menu(gpointer menu)
{
    GList *children = gtk_container_get_children(menu);
    int position = 0;

    for (GList *l = children; l; l = l->next, position++) {
        gpointer item = l->data;
        if (!g_object_get_data(item, LINK_TYPE_KEY) || g_object_get_data(item, DONE_KEY))
            continue;

        char *url = link_url(item);
        if (url) {
            g_object_set_data(item, DONE_KEY, (gpointer)1);
            add_item(menu, item, position + 1, "Open Link in Disposable Qube", (void *)on_open_in_dvm, url);
            add_item(menu, item, position + 2, "Open Link in Qube", (void *)on_open_in_qube, url);
            g_free(url);
        }
        break;
    }
    g_list_free(children);
}

static gboolean on_show(void *ihint, guint n, const void *params, gpointer data)
{
    (void)ihint; (void)data;
    if (n < 1) return 1;
    gpointer w = g_value_get_object(params);   /* params[0] = the instance */
    if (w && g_type_check_instance_is_a(w, gtk_menu_get_type()))
        extend_menu(w);
    return 1;  /* keep the hook */
}

void gtk_module_init(int *argc, char ***argv)
{
    (void)argc; (void)argv;
    const char *prgname = g_get_prgname();
    if (!prgname || strcmp(prgname, "xfce4-terminal"))
        return;

    /* the module may load before any widget exists: make sure the class (and so
       its "show" signal) is set up, then hook it */
    g_type_class_ref(gtk_widget_get_type());
    guint id = g_signal_lookup("show", gtk_widget_get_type());
    if (id)
        g_signal_add_emission_hook(id, 0, on_show, 0, 0);
}
