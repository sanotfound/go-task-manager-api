package services

import (
	"context"
	"encoding/json"
	"errors"
	"fmt"
	"os"
	"strconv"
	"sync"
	"time"

	"trabalho_api/internal/appfiles"
	"trabalho_api/models"

	"golang.org/x/oauth2"
	"golang.org/x/oauth2/google"
	"google.golang.org/api/calendar/v3"
	"google.golang.org/api/option"
)

const (
	credentialsFileEnv     = "GOOGLE_CREDENTIALS_FILE"
	tokenFileEnv           = "GOOGLE_TOKEN_FILE"
	defaultCredentialsFile = "data/credentials.json"
	defaultTokenFile       = "data/google_token.json"
	legacyCredentialsFile  = "credentials.json"
	legacyTokenFile        = "google_token.json"
	defaultCallbackURL     = "http://localhost:8080/google/auth/callback"
)

type GoogleAuthStatus struct {
	Configured bool   `json:"configured"`
	Connected  bool   `json:"connected"`
	Message    string `json:"message"`
}

type CalendarEvent struct {
	ID      string `json:"id"`
	Summary string `json:"summary"`
	Start   string `json:"start"`
	End     string `json:"end"`
}

type GoogleCalendarService struct {
	mu              sync.Mutex
	credentialsFile string
	tokenFile       string
	redirectURL     string
	pendingStates   map[string]time.Time
}

type googleWebCredentialsFile struct {
	Web googleWebCredentials `json:"web"`
}

type googleWebCredentials struct {
	ClientID     string `json:"client_id"`
	ClientSecret string `json:"client_secret"`
	AuthURI      string `json:"auth_uri"`
	TokenURI     string `json:"token_uri"`
}

func NewGoogleCalendarService() *GoogleCalendarService {
	redirectURL := os.Getenv("GOOGLE_REDIRECT_URL")
	if redirectURL == "" {
		redirectURL = defaultCallbackURL
	}

	return &GoogleCalendarService{
		credentialsFile: appfiles.ReadPath(credentialsFileEnv, defaultCredentialsFile, legacyCredentialsFile),
		tokenFile:       appfiles.WritePath(tokenFileEnv, defaultTokenFile),
		redirectURL:     redirectURL,
		pendingStates:   make(map[string]time.Time),
	}
}

func (s *GoogleCalendarService) Status() GoogleAuthStatus {
	if !s.IsConfigured() {
		return GoogleAuthStatus{
			Configured: false,
			Connected:  false,
			Message:    "Credenciais do Google Calendar nao foram configuradas.",
		}
	}

	if _, err := s.tokenFromFile(); err != nil {
		return GoogleAuthStatus{
			Configured: true,
			Connected:  false,
			Message:    "A conta Google ainda nao foi conectada.",
		}
	}

	return GoogleAuthStatus{
		Configured: true,
		Connected:  true,
		Message:    "A conta Google foi conectada e a sincronizacao pode ser feita.",
	}
}

func (s *GoogleCalendarService) IsConfigured() bool {
	_, err := s.oauthConfig()
	return err == nil
}

func (s *GoogleCalendarService) CreateAuthURL() (string, error) {
	config, err := s.oauthConfig()
	if err != nil {
		return "", err
	}

	state := strconv.FormatInt(time.Now().UnixNano(), 10)

	s.mu.Lock()
	s.pendingStates[state] = time.Now().Add(15 * time.Minute)
	s.mu.Unlock()

	s.cleanupExpiredStates()

	return config.AuthCodeURL(state, oauth2.AccessTypeOffline, oauth2.ApprovalForce), nil
}

func (s *GoogleCalendarService) HandleCallback(code, state string) error {
	if !s.consumeState(state) {
		return errors.New("estado OAuth invalido ou expirado")
	}

	config, err := s.oauthConfig()
	if err != nil {
		return err
	}

	token, err := config.Exchange(context.Background(), code)
	if err != nil {
		return err
	}

	return s.saveToken(token)
}

func (s *GoogleCalendarService) ListUpcomingEvents(maxResults int64) ([]CalendarEvent, error) {
	srv, err := s.calendarService()
	if err != nil {
		return nil, err
	}

	now := time.Now().Format(time.RFC3339)
	events, err := srv.Events.List("primary").
		ShowDeleted(false).
		SingleEvents(true).
		TimeMin(now).
		MaxResults(maxResults).
		OrderBy("startTime").
		Do()
	if err != nil {
		return nil, err
	}

	result := make([]CalendarEvent, 0, len(events.Items))
	for _, item := range events.Items {
		start := item.Start.DateTime
		if start == "" {
			start = item.Start.Date
		}

		end := item.End.DateTime
		if end == "" {
			end = item.End.Date
		}

		result = append(result, CalendarEvent{
			ID:      item.Id,
			Summary: item.Summary,
			Start:   start,
			End:     end,
		})
	}

	return result, nil
}

func (s *GoogleCalendarService) SyncTask(task models.Task) (string, error) {
	if task.DataLimite == "" {
		return "", nil
	}

	srv, err := s.calendarService()
	if err != nil {
		return "", err
	}

	startDate, endDate, err := eventDates(task.DataLimite)
	if err != nil {
		return "", err
	}

	event := &calendar.Event{
		Summary:     task.Titulo,
		Description: fmt.Sprintf("%s\n\nStatus: %s\nPrioridade: %s", task.Descricao, task.Status, task.Prioridade),
		Start:       &calendar.EventDateTime{Date: startDate},
		End:         &calendar.EventDateTime{Date: endDate},
	}

	if task.GoogleEventID != "" {
		updated, err := srv.Events.Update("primary", task.GoogleEventID, event).Do()
		if err != nil {
			return "", err
		}
		return updated.Id, nil
	}

	created, err := srv.Events.Insert("primary", event).Do()
	if err != nil {
		return "", err
	}

	return created.Id, nil
}

func (s *GoogleCalendarService) DeleteTaskEvent(eventID string) error {
	if eventID == "" {
		return nil
	}

	srv, err := s.calendarService()
	if err != nil {
		return err
	}

	return srv.Events.Delete("primary", eventID).Do()
}

func (s *GoogleCalendarService) oauthConfig() (*oauth2.Config, error) {
	if clientID := os.Getenv("GOOGLE_CLIENT_ID"); clientID != "" {
		clientSecret := os.Getenv("GOOGLE_CLIENT_SECRET")
		if clientSecret == "" {
			return nil, errors.New("GOOGLE_CLIENT_SECRET nao foi definido")
		}

		return &oauth2.Config{
			ClientID:     clientID,
			ClientSecret: clientSecret,
			RedirectURL:  s.redirectURL,
			Scopes: []string{
				calendar.CalendarEventsScope,
			},
			Endpoint: google.Endpoint,
		}, nil
	}

	data, err := os.ReadFile(s.credentialsFile)
	if err != nil {
		return nil, errors.New("arquivo credentials.json nao foi encontrado")
	}

	config, err := google.ConfigFromJSON(data, calendar.CalendarEventsScope)
	if err == nil {
		config.RedirectURL = s.redirectURL
		return config, nil
	}

	var webCredentialsFile googleWebCredentialsFile
	if decodeErr := json.Unmarshal(data, &webCredentialsFile); decodeErr != nil {
		return nil, err
	}

	if webCredentialsFile.Web.ClientID == "" || webCredentialsFile.Web.ClientSecret == "" {
		return nil, err
	}

	authURL := webCredentialsFile.Web.AuthURI
	if authURL == "" {
		authURL = google.Endpoint.AuthURL
	}

	tokenURL := webCredentialsFile.Web.TokenURI
	if tokenURL == "" {
		tokenURL = google.Endpoint.TokenURL
	}

	return &oauth2.Config{
		ClientID:     webCredentialsFile.Web.ClientID,
		ClientSecret: webCredentialsFile.Web.ClientSecret,
		RedirectURL:  s.redirectURL,
		Scopes: []string{
			calendar.CalendarEventsScope,
		},
		Endpoint: oauth2.Endpoint{
			AuthURL:  authURL,
			TokenURL: tokenURL,
		},
	}, nil
}

func (s *GoogleCalendarService) calendarService() (*calendar.Service, error) {
	config, err := s.oauthConfig()
	if err != nil {
		return nil, err
	}

	token, err := s.tokenFromFile()
	if err != nil {
		return nil, errors.New("nenhum token Google foi encontrado; conecte a conta primeiro")
	}

	client := config.Client(context.Background(), token)

	return calendar.NewService(context.Background(), option.WithHTTPClient(client))
}

func (s *GoogleCalendarService) tokenFromFile() (*oauth2.Token, error) {
	file, err := os.Open(appfiles.ReadPath(tokenFileEnv, s.tokenFile, legacyTokenFile))
	if err != nil {
		return nil, err
	}
	defer file.Close()

	token := &oauth2.Token{}
	if err := json.NewDecoder(file).Decode(token); err != nil {
		return nil, err
	}

	return token, nil
}

func (s *GoogleCalendarService) saveToken(token *oauth2.Token) error {
	path := appfiles.WritePath(tokenFileEnv, s.tokenFile)
	if err := appfiles.EnsureParentDir(path); err != nil {
		return err
	}

	file, err := os.OpenFile(path, os.O_RDWR|os.O_CREATE|os.O_TRUNC, 0600)
	if err != nil {
		return err
	}
	defer file.Close()

	return json.NewEncoder(file).Encode(token)
}

func (s *GoogleCalendarService) cleanupExpiredStates() {
	s.mu.Lock()
	defer s.mu.Unlock()

	now := time.Now()
	for state, expiresAt := range s.pendingStates {
		if now.After(expiresAt) {
			delete(s.pendingStates, state)
		}
	}
}

func (s *GoogleCalendarService) consumeState(state string) bool {
	s.mu.Lock()
	defer s.mu.Unlock()

	expiresAt, ok := s.pendingStates[state]
	if !ok {
		return false
	}

	delete(s.pendingStates, state)

	return time.Now().Before(expiresAt)
}

func eventDates(rawDate string) (string, string, error) {
	date, err := time.Parse("2006-01-02", rawDate)
	if err != nil {
		return "", "", errors.New("data_limite deve usar o formato YYYY-MM-DD")
	}

	return date.Format("2006-01-02"), date.Add(24 * time.Hour).Format("2006-01-02"), nil
}

func EventDatesForValidation(rawDate string) (string, string, error) {
	return eventDates(rawDate)
}
